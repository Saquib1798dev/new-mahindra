require 'zip'
class SubManifest < ActiveRecord::Base
  # stampable
  
  belongs_to      :manifest
  belongs_to      :entry_facility, :class_name => 'Facility'
  belongs_to      :exit_facility, :class_name => 'Facility'
  belongs_to      :entry_planned_stop, :class_name => 'PlannedStop'
  belongs_to      :exit_planned_stop, :class_name => 'PlannedStop'
  has_many        :manifest_lrs
  has_many        :lrs, through: :manifest_lrs
  has_many        :active_manifest_lrs, -> { where({ status: ManifestLr::ACTIVE_STATUS_LIST })}, class_name: 'ManifestLr'
  has_many        :added_lrs, class_name: 'Lr', through: :active_manifest_lrs, source: :lr
  has_many        :unloaded_manifest_lrs, -> { where({ status: ManifestLr::UNLOADED_STATUS_LIST })}, class_name: 'ManifestLr'
  has_many        :unloaded_lrs, class_name: 'Lr', through: :unloaded_manifest_lrs, source: :lr
  has_many        :eway_apis, dependent: :destroy

  validate        :validate_consolidated_eway_bill_status

  SM_STATE_CLOSED = "CLOSED"

  def display_number
    "#{manifest.try(:number).to_s}-#{number}"
  end

  def lrs_count
    manifest_lrs.count
  end

  def lrs_total_weight
    manifest.total_weight_in_tonnes(lrs).round(3)
  end

  def lrs_total_weight_in_kgs
    manifest.total_weight_in_kgs(lrs).round(3)
  end

  def lrs_total_chargable_weight
    manifest.total_chargable_weight_in_tonnes(lrs).round(3)
  end

  def lrs_total_chargable_weight_in_kgs
    manifest.total_chargable_weight_in_kgs(lrs).round(3)
  end

  def lrs_chargable_weight_utilization_percentage
    manifest.chargable_weight_utilized_percentage(lrs).round(3)
  end

  def lrs_total_volumetric_weight
    manifest.total_volumetric_weight_in_tonnes(lrs).round(3)
  end

  def lrs_total_items
    manifest.total_items(lrs)
  end

  def lrs_total_volume_in_cft
    manifest.total_volume_in_cft(lrs).round(3)
  end

  def unloaded_lrs_count
    unloaded_manifest_lrs.count
  end

  def unloaded_lrs_total_weight
    manifest.total_weight_in_tonnes(unloaded_lrs).round(3)
  end

  def unloaded_lrs_total_chargable_weight
    manifest.total_chargable_weight_in_tonnes(unloaded_lrs).round(3)
  end

  def unloaded_lrs_total_chargable_weight_in_kgs
    manifest.total_chargable_weight_in_kgs(unloaded_lrs).round(3)
  end

  def unloaded_lrs_total_volumetric_weight
    manifest.total_volumetric_weight_in_tonnes(unloaded_lrs).round(3)
  end

  def unloaded_lrs_total_items
    manifest.total_items(unloaded_lrs)
  end

  def status
    SM_STATE_CLOSED if manifest_lrs.all?(&:unloaded?)
  end

  def origin
    entry_facility.try(:name)
  end

  def origin_code
    entry_facility.try(:code)
  end

  def destination
    exit_facility.try(:name)
  end

  def destination_code
    exit_facility.try(:code)
  end

  def get_exit_facility
    val_str = ""
    fac = exit_facility
    val_str = "#{fac.code.present? ? fac.code : fac.name}(#{fac.city}, #{fac.state})"
  end

  def is_delivery_sub_manifest
    marked_as_direct_delvery?
  end

  def origin_geo_vector
    entry_facility.try(:coordinate).try(:geo_vector)
  end

  def destination_geo_vector
    exit_facility.try(:coordinate).try(:geo_vector)
  end

  def arc
    @arc ||= ShipX::GeoArc.new(origin_geo_vector, destination_geo_vector) if origin_geo_vector.present? && destination_geo_vector.present?
  end

  def distance
    @d ||= @d.presence || arc.try(:length) || 0.0
    @d.zero? ? 1.0 : @d
  end

  def ton_kilometer
    lrs.map(&:chargable_weight_in_tonnes).compact.sum * distance
  end

  def update_vehicle_utilization!(total_distance)
    self.weight_utilized            = get_utilization_by(lrs_total_weight, total_distance)
    self.volume_utilized            = get_utilization_by(lrs_total_volume_in_cft, total_distance)
    self.chargable_weight_utilized  = get_utilization_by(lrs_total_chargable_weight, total_distance)
    save!
  end

  def get_utilization_by(utilized, total_distance)
    return utilized if total_distance.to_f <= 0
    (utilized * distance.to_f) / total_distance
  end

  def closed?
    self.status == SM_STATE_CLOSED
  end

  def trigger_consolidate_eway_process
    EwayApi.create!(sub_manifest_id: self.id, api_process_type: EwayApi::API_TYPE_CONSOLIDATION)
  end

  def can_be_consolidated?
    return false unless lrs.size > 0
    valid_ci_arr = lrs.map(&:consignment_invoice).flatten.select{|_ci| _ci.send(:requires_eway_bill?) }
    valid_ci_arr.present?
  end

  def humanize_eway_status(status)
    return "-" unless status.present?
    status.titleize.gsub(/Consolidation /, "")
  end

  def emailbody_xml(event=nil)
    procs = Proc.new do |op, rec|
      op[:builder].tag!('lr-numbers', rec.lrs.map(&:number).join(','))
      op[:builder].tag!('trip-number', rec.manifest.try(&:number))
    end

    methods = [:number]
    to_xml(skip_instruct: true, only: {}, methods: methods, procs: procs, include: {}, root: 'eventable')
  end

  def generate_pdf_and_send_email(email_ids, current_company, current_user)
    email_subject = "Submanifest Number #{self.manifest.try(:number)}-#{self.number} LR Prints"
    attachments = Hash.new
    stringio = Zip::OutputStream.write_buffer do |zio|
      self.lrs.each do |lr|
        lr.generate_barcode
        print_template_name = lr.print_template(current_company)
        file_name ="#{lr.number}.pdf"
        companies = [lr.original_shipper_id, lr.shipper_id, lr.service_provider_id].compact

        attachments[file_name] = PdfHelper.generate_pdf(print_template_name, lr.print_xml, companies, lr.provided_service_name)

        zio.put_next_entry(file_name)
        zio << attachments[file_name]
      end
    end

    stringio.rewind
    binary_data = stringio.sysread
    zip_name = "Submanifest " + self.manifest.number + "-" + self.number.to_s + " LR Prints.zip"
    content = email_content("email_submanifest_lrs", self)
    NotificationMailer.mail_with_attachments(self,email_ids, email_subject, content, {zip_name => binary_data}).deliver!
    self.manifest.create_general_event({description: "Submanifest LR's emailed to: #{email_ids.join(', ')}", reported_by: current_user.name, creator_id: current_user.id })
  end

  private

  def email_content(template_base_name,submanifest=nil)
    company_ids = [submanifest.manifest.try(:service_provider_id).presence].compact
    template = TemplateHelper.template(EMAIL, template_base_name, company_ids)
    ShipX::Xslt.new(template).apply_to(submanifest.emailbody_xml)
  end

  def validate_consolidated_eway_bill_status
    return if consolidated_eway_bill_status.blank? || EwayApi.valid_consolidated_status?(consolidated_eway_bill_status)
    errors.add(:consolidated_eway_bill_status, "^Invalid Consolidated EWay Bill Status")
  end
end

# == Schema Information
#
# Table name: sub_manifests
#
#  id                            :integer          not null, primary key
#  manifest_id                   :integer
#  number                        :integer
#  entry_facility_id             :integer
#  exit_facility_id              :integer
#  creator_id                    :integer
#  updater_id                    :integer
#  created_at                    :datetime
#  updated_at                    :datetime
#  weight_utilized               :decimal(12, 3)
#  volume_utilized               :decimal(12, 3)
#  chargable_weight_utilized     :decimal(12, 3)
#  entry_planned_stop_id         :integer
#  exit_planned_stop_id          :integer
#  loaded_wt                     :decimal(12, 3)
#  unloaded_wt                   :decimal(12, 3)
#  loaded_vol                    :decimal(12, 3)
#  unloaded_vol                  :decimal(12, 3)
#  loaded_ch_wt                  :decimal(12, 3)
#  unloaded_ch_wt                :decimal(12, 3)
#  consolidated_eway_bill_number :string(255)
#  consolidated_eway_bill_status :string(255)
#  marked_as_direct_delvery      :boolean
#  original_exit_facility_id     :integer
#
# Indexes
#
#  index_sub_manifests_on_manifest_id_and_number  (manifest_id,number) UNIQUE
#
