class SupportUtil < ActiveRecord::Base
require 'roo'
require 'open-uri'
 def self.importer(support_type, file, current_user, shipper_id)
  _importer = true
    begin
      spreadsheet = open_file(file) if file.present?
      header = spreadsheet.row(1).compact.map(&:downcase)
      return "Uploading file should match header names" if self.check_header_names(support_type, header)
      su = SupportUtil.create!(document_file_name: file.original_filename.split('.').first.to_s+".csv", document_content_type: file.content_type, document_file_size: file.size, creator_id: current_user.id, action: support_type)
      filename = File.join(Rails.root.to_s + "/misc/file_uploaded/error/", su.id.to_s+"_"+file.original_filename.split('.').first.to_s+".csv")
      su.update_attributes!(error_file_path: filename)      
      File.open(filename, 'w') do |f|
        f.puts( (header.map(&:titleize) << "Status").join(",") )
      end
      File.open(filename, 'a') do |f|
        (2..spreadsheet.last_row).each do |i|
          if support_type.downcase == 'change service'
            row = Hash[[header, spreadsheet.row(i)].transpose]
            number = TranstechHelper.sanitize_xlsx_str(row["lr"].to_s)
            lr = Lr.where(number: number).uncanceled.detect{|lr| lr.shipper_id == shipper_id || lr.original_shipper_id == shipper_id}
            if lr.blank?
              to = TransportOrder.where(number: number).uncanceled.last
              requestable = to.try(:requestable)
              lr = [requestable].detect{|lr| lr.shipper_id == shipper_id || lr.original_shipper_id == shipper_id} if requestable.present? && requestable.is_a?(Lr)
            end
            reason = "LR# #{row["lr"]} is not found"  unless lr.present?
            reason = "NEW SERVICE NAME Can't be blank" unless row["new service name"].present?
            reason =  self.change_service(lr, row["new service name"], row["old service name"]) if lr.present? && reason.blank?
            f.puts( (row.values.map(&:to_s).map(&:titleize)<< reason).join(",") )
          end
        end
        f.close
      end
    rescue Exception => ex
      # log_error(ex)
    end
    raise ShipxException.new("Unable to process the file", self) unless _importer.present?
    _importer
  end


  def self.check_header_names(support_type, header)
    if support_type.downcase == 'change service'
      true unless header == ["lr", "new service name", "old service name"]
    end
  end

  def self.open_file(file)
    tmp = file.tempfile
    file_path = File.join(Rails.root.to_s + "/misc/file_uploaded/incoming", file.original_filename)
    extname = File.extname(file.original_filename)
    FileUtils.cp tmp.path, file_path    
    case File.extname(file.original_filename)
      when '.csv' then Roo::CSV.new(file.path, file_warning: :ignore)
      when '.xls' then Roo::Excel.new(file.path, file_warning: :ignore)
      when '.xlsx' then Roo::Excelx.new(file.path, file_warning: :ignore)
      else raise "Unknown file type: #{file.original_filename}"
    end
  end

  def self.change_service(transport_order,  new_service_option_name, old_service_option_name=nil)
    return "not processing #{transport_order}" unless transport_order.is_a?(Lr) || transport_order.is_a?(Challan)
    return "not procesing #{transport_order.try(:number)}, #{new_service_option_name}" if transport_order.blank? || new_service_option_name.blank? 

    number = transport_order.number
    old_pso = transport_order.provided_service_option
    sp = transport_order.service_provider
    #lr= Lr.find_by_number "#{transport_order.number}"
    #return "Cannot edit Lr has already been Dispatched" if  lr.status=="Dispatched" || lr.status=="Delivered"
    return "old service name not matching for #{transport_order.number} #{old_pso.try(:name)} #{old_service_option_name}" if old_service_option_name.present? && !old_pso.name.upcase.include?(old_service_option_name.upcase)

    new_psos = sp.provided_service_options.where(is_disabled: false).select{|pso| pso.name.upcase == new_service_option_name.upcase}; new_psos.size
    new_pso = new_psos.first if new_psos.size == 1
    validation_msgs = []
    validation_msgs << "already submitted invoiced" if transport_order.try(:invoice).try(:submitted?)
    validation_msgs << "new service not found for #{number} #{new_service_option_name}" if new_pso.blank?
    validation_msgs << "Can't change different load service" if (transport_order.provided_service_option.service.is_partial_load != new_pso.service.is_partial_load || transport_order.provided_service_option.service.is_full_load != new_pso.service.is_full_load)

    outsourced_from_lr = transport_order.outsourced_from_lr
     if outsourced_from_lr.present?
        primary_provided_service_option_id = outsourced_from_lr.service_provider.provided_service_options.where(is_disabled: false).detect{|pso| pso.name.upcase == new_service_option_name.upcase }.try(:id)
       validation_msgs << "Primary BA is not subscribed for #{new_service_option_name.upcase} service" if primary_provided_service_option_id.blank?
     end
    secondary_transport_order = transport_order.secondary_transport_order
     if secondary_transport_order.present? && !transport_order.outsourced_to_shipx_customer?
             secondary_provided_service_option_id = secondary_transport_order.service_provider.provided_service_options.where(is_disabled: false).detect{|pso| pso.name.upcase == new_service_option_name.upcase}.try(:id)
            validation_msgs << "Secondary BA is not subscribed for #{new_service_option_name.upcase} service" if secondary_provided_service_option_id.blank?
      end
    if transport_order.respond_to?(:requestable) && transport_order.requestable.is_a?(Lr)
      requestable = transport_order.requestable
      req_provided_service_option_id = requestable.service_provider.provided_service_options.where(is_disabled: false).detect{|pso| pso.name.upcase == new_service_option_name.upcase}.try(:id)
      validation_msgs << "Requestable BA is not subscribed for #{new_service_option_name.upcase} service" if req_provided_service_option_id.blank?
    end
    if validation_msgs.blank?
        if new_pso.present?
          transport_order.update_attributes!(provided_service_option_id: new_pso.try(:id), invoice_id: nil)
          #test case 1

          if SidekiqWorker.is_worker_active?(AssignServiceLaneWorker)
            if transport_order.is_a?(Lr)
              AssignServiceWorker.perform_in(20.seconds, transport_order&.id)
            end
          else
            transport_order.send_later(:assign_service_lane) if transport_order.is_a?(Lr)
          end
          
        end
        secondary_transport_order.update_attributes!(provided_service_option_id: secondary_provided_service_option_id) if secondary_provided_service_option_id.present?
        requestable.update_attributes!(provided_service_option_id: req_provided_service_option_id) if req_provided_service_option_id.present?
        return "Updated"
    else
       return validation_msgs
    end
  end

  def get_error_file_name(file_upload)
    basename = File.basename(file_upload.document_file_name)
    outdir = Rails.root.to_s + '/public/file_upload_error/'
    ext = File.extname(basename).presence
    error_file_name = (ext ? id.to_s + "_" + basename.split(".")[0..-2].join('.') : id.to_s + "_" + basename) + '_error' + ext.to_s
    path = outdir + error_file_name
    return path, error_file_name
  end

  def self.support_util_actions
    ['Select','Change Service']
  end

end
# == Schema Information
#
# Table name: support_utils
#
#  id                    :integer          not null, primary key
#  created_at            :datetime         not null
#  updated_at            :datetime         not null
#  document_file_name    :string(255)
#  document_content_type :string(255)
#  document_file_size    :string(255)
#  document_updated_at   :string(255)
#  action                :string(255)
#  status                :string(255)
#  creator_id            :integer
#  updater_id            :integer
#  error_file_path       :string(255)
#

#
