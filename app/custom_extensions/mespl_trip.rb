class MesplTrip
  class << self
    def mespl_params
      return @mespl_params if @mespl_params
      begin
        _params = YAML.load_file('app/custom_extensions/mespl_attributes.yml')
      rescue
        puts("########## Unable to load MESPL Params")
        _params = Hash.new
      end
      @mespl_params = _params[:mespl]
      @mespl_params
    end

    def services
      mespl_params[:services].nil? ? ["HNS-Normal", "HNS-Premium"] : mespl_params[:services]
    end

    def remote_url
      mespl_params[:remote_url].nil? ? "mllsftp.mahindralogistics.com" : mespl_params[:remote_url]
    end

    def remote_user_name
      mespl_params[:remote_user_name].nil? ? "logifreight" : mespl_params[:remote_user_name]
    end

    def remote_password
      mespl_params[:remote_password].nil? ? "P@$$w0rd@2023" : mespl_params[:remote_password]
    end

    def remote_path
      mespl_params[:remote_path].nil? ? "./MESPL/Test" : mespl_params[:remote_path]
    end

    def valid_trip_for_mespl(params)
      event = params[:called_for]
      manifest = event.eventable
      return unless manifest.is_a?(Manifest)
      return can_lrs_to_be_transferred?(manifest)
    end

    def can_lrs_to_be_transferred?(manifest)
      manifest.pickup? && manifest.notes != "Transferred to MESPL" && manifest.lrs.map(&:master_lr).flatten.detect{|lr|  lr.shipper.company_ref1.blank? || !lr.provided_service_name.in?(services) }.blank?
    end

  end

  def send_lr_details_to_mespl_sftp(params, retry_count=1)
    task = params[:task]
    return unless task.task_type_name == "MESPL"
    Rails.logger.info("MESPL Task Entry #{task.reference} | #{retry_count}")
    if retry_count == 5
      task.update_task({state: "rejected" ,ct_task: {notes: "Max Retry Reached(5): Please upload Manually"}})
      return
    end
    manifest = task.trackable
    return if task.closed?
    return unless manifest.is_a?(Manifest)
    return if manifest.notes == "Transferred to MESPL"
    all_errors = []
    manifest.lrs.each do |lr|
      lr = lr.master_lr
      error = ""
      #error = "No package labels available" if error.blank? && (lr.shipper.company_ref1 == "MLLM0" ? lr.display_package_items.map(&:label).try(:join, ", ") : lr.package_labels.try(:map){|p| p.first}.try(:join, ', ') ).blank?
      error = "Invalid Invoice/Eway" if error.blank? && lr.consignment_invoice.detect{|c| c.invoice_number.blank? || (c.eway_bill_number.blank? && c.invoice_value.to_f > 50000)}.present?
      error = "Invalid Dimensions" if error.blank? && lr.lr_contents.detect{|lc| lc.uom.blank? || !lc.dimensions_given?}.present?
      all_errors << {error => lr.number} if error.present?
    end

    if all_errors.compact.compact.count > 0
      message = "MESPL Failed to Transfer : " + all_errors.group_by(&:keys).map{|k,v| "#{k.first}: (#{v.map(&:values).join(', ')})" }.join(", ")
      generate_general_event(task, message)
      if SidekiqWorker.is_worker_active?(MesplTripSendLrDetailsToMesplSftpWorker)
        Rails.logger.info("MesplTrip---send_lr_details_to_mespl_sftp---MesplTripSendLrDetailsToMesplSftpWorker---")
        MesplTripSendLrDetailsToMesplSftpWorker.set(queue: "addnl", wait: (retry_count * 2).minutes).perform_async(self.id, self.class.name, { task: task }, retry_count + 1)
      else
        Rails.logger.info("MesplTrip---send_lr_details_to_mespl_sftp---DelayedJob---")
        send_later_with_options({run_at: (retry_count * 2).minutes.since, queue: "mespl"}, :send_lr_details_to_mespl_sftp, {task: task}, retry_count + 1)
      end
      return
    end

    file_name = "#{manifest.number}.csv"
    file_path = "/tmp/#{file_name}"
    remote_dir = (manifest.shipper.presence || manifest.lrs&.first&.master_lr&.shipper).try(:company_ref1)
    CSV.open(file_path, "w+") do |csv|
      csv << ["Grouping Id*", "Client Reference No", "Cnote", "Client Code*", "Total boxes*", "Gross Weight(Kg)", "Consignor Name*", "Consignor GSTIN", "Consignor PAN", "From address*", "From Address Floor No", "From Pin Code*", "Consignor Contact Name*", "Consignor Contact Person Number*", "Consignor email", "Consignee Name*", "Consignee GSTIN", "Consignee PAN", "To address*", "To Address Floor No", "To Pin Code*", "Consignee Contact Name*", "Consignee Contact Person Number*", "Consignee email", "Unit of Box Dimensions(IN/CM)", "Box length", "Box breadth", "Box height", "Box count (with this dimension)", "Invoice Number", "Invoice Value", "E-Waybill Number", "Payment Mode (PAID/TO_PAY)", "Payment Amount", "Packaging", "Contents", "Is Fragile", "Is Liquid", "Is Hazardous", "Is DACC", "Barcode List", "Scheduled Booking Date Time", "Delivery Type", "Appointment Id", "Appointment Date Time", "COD Applicable", "COD Type", "COD Amount", "COD In Favour Of"]
      manifest.lrs.preload(:consignment_invoice, :lr_contents, :shipper).find_in_batches(:batch_size => 50) do |lrs|
        lrs.each do |lr|
          lr = lr.master_lr
          cids = []
          lr.lr_contents.each do |lc|
            uom = lc.uom.present? && lc.length.present? ? (lc.uom == "inches" ? "IN" : "MM") : ""
            cis = ConsignmentInvoice.where(:lr_id => lr.id, :delivery_order_number => lc.delivery_order_number)
            ci = cis.count > 1 ? cis.where("id not in (?)", cids.blank? ? [0] : cids).try(:first) : cis.try(:first)
            cids << ci.try(:id)
            csv << [lr.number.to_s, lr.number.to_s, '', lr.shipper.try(:company_ref1), lr.total_units, lr.weight.to_f, lr.consignor_company_name.try(:strip), lr.consignor_address.try(:gst_no),
               lr.consignor_address.try(:tin), lr.consignor_address.try(:city).presence || lr.consignor_city, "", lr.consignor_address.try(:pin).presence || lr.consignor_pin, lr.consignor_name.in?(["", nil, "NA"]) ? "XYZ" : lr.consignor_name.gsub(/[^0-9a-zA-Z\s]/, ' '), lr.try(:consignor_phone).in?(["", nil]) ? "9999999999" : TranstechHelper.parse_mobile_number(lr.consignor_phone), "",
               lr.consignee_company_name.try(:strip), lr.consignee_address.try(:gst_no),
               lr.consignee_address.try(:tin), lr.consignee_address.try(:city).presence || lr.consignee_city, "", lr.consignee_address.try(:pin).presence || lr.consignee_pin, lr.consignee_name.in?(["", nil, "NA"]) ? "XYZ" : lr.consignor_name.gsub(/[^0-9a-zA-Z\s]/, ' '), lr.try(:consignee_phone).in?(["", nil]) ? "9999999999" : TranstechHelper.parse_mobile_number(lr.consignee_phone), "",
               uom, lc.length, lc.width, lc.height, lc.units, ci.try(:invoice_number), ci.try(:invoice_value), ci.try(:eway_bill_number).to_s,
               lr.payment_mode == "to_bill" ? "PAID" : "TO_PAY", "","","","","","","",lr.package_labels.try(:map){|p| p.first}.try(:join, ', '), "",
               "","","","","","",""
            ]
          end
          invoices = lr.consignment_invoice.where("id not in (?)", cids)
          invoices.each do |ci|
            csv << [lr.number.to_s, lr.number.to_s, '', lr.shipper.try(:company_ref1), lr.total_units, lr.weight.to_f, lr.consignor_company_name.try(:strip), lr.consignor_address.try(:gst_no),
               lr.consignor_address.try(:tin), lr.consignor_address.try(:city).presence || lr.consignor_city, "", lr.consignor_address.try(:pin).presence || lr.consignor_pin, lr.consignor_name.in?(["", nil, "NA"]) ? "XYZ" : lr.consignor_name.gsub(/[^0-9a-zA-Z\s]/, ' '), lr.try(:consignor_phone).in?(["", nil]) ? "9999999999" : TranstechHelper.parse_mobile_number(lr.consignor_phone), "",
               lr.consignee_company_name.try(:strip), lr.consignee_address.try(:gst_no),
               lr.consignee_address.try(:tin), lr.consignee_address.try(:city).presence || lr.consignee_city, "", lr.consignee_address.try(:pin).presence || lr.consignee_pin, lr.consignee_name.in?(["", nil, "NA"]) ? "XYZ" : lr.consignor_name.gsub(/[^0-9a-zA-Z\s]/, ' '), lr.try(:consignee_phone).in?(["", nil]) ? "9999999999" : TranstechHelper.parse_mobile_number(lr.consignee_phone), "",
               '', '', '', '', '', ci.try(:invoice_number), ci.try(:invoice_value), ci.try(:eway_bill_number).to_s,
               lr.payment_mode == "to_bill" ? "PAID" : "TO_PAY", "","","","","","","",lr.package_labels.try(:map){|p| p.first}.try(:join, ', '), "",
               "","","","","","",""
            ]
          end
        end
      end
    end
    flag = data_push(file_path, file_name, remote_dir)
    puts "Flag value after push method: #{flag}"
    if flag == true
      task.update_task({state: "approved" ,ct_task: {notes: "Transferred to MESPL #{MesplTrip.remote_path}/#{remote_dir}/#{file_name}"}})
      Rails.logger.info("Task inside flag : #{task.inspect}")
      manifest.update_attributes(notes: "Transferred to MESPL")
      puts "Update manifest"
    else
      generate_general_event(task, "Task Failed: #{flag}")
      raise ShipxException.new("MESPL Transfer Failed: #{flag}", manifest)
    end
  end

  def generate_general_event(task, notes="")
    task.events.create!(event_type: Event::GENERAL,
                        event_master_record_id: EventMasterRecord.where(entity_type: task.class.name, name: Event::GENERAL).first.try(:id),
                        occurred_at: Time.current,
                        description: notes
                       )
  end

  def data_push(file_path, file_name, remote_dir)
    flag = false
    begin
      Rails.logger.info("MESPL SFTP TRANSFER #{file_name} => #{MesplTrip.remote_path}/#{remote_dir}")
      sftp = Net::SFTP.start(MesplTrip.remote_url,MesplTrip.remote_user_name,:password=>MesplTrip.remote_password,:port => 443)
        begin
          if sftp.stat!(MesplTrip.remote_path)
            sftp.remove("#{MesplTrip.remote_path}/#{remote_dir}/#{file_name}")
            sftp.upload!(file_path,"#{MesplTrip.remote_path}/#{remote_dir}/#{file_name}")
            flag = true
          end
        rescue Net::SFTP::StatusException => e
          Rails.logger.error("Error uploading file: #{e.message}")
          flag = e.message
        end
      #end

      if flag
        File.delete(file_path)
      end
    rescue Net::SFTP::Exception => e
      Rails.logger.error("Error connecting to SFTP server: #{e.message}")
      flag = e.message
    end
    Rails.logger.info("SFTP return flag value : #{flag}")
    flag
  end
end

