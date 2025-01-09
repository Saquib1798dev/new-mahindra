class DepsIncident < ActiveRecord::Base
  # stampable
  include AdditionalRefConcern
  Manifest

  belongs_to :facility
  belongs_to :lr
  belongs_to :manifest

  belongs_to :assigned_user, class_name: 'User'
  belongs_to :closed_by, class_name: 'User', foreign_key: 'closed_by_uid'

  has_many   :deps_incident_details, dependent: :destroy
  has_many   :attachments, as: :attachable, dependent: :destroy, class_name: '::Attachment'
  has_many     :analytics_jobs,            as: :entity, :dependent => :destroy
  has_many   :events, as: :eventable, dependent: :destroy

  after_save    :trigger_analytics_job
  after_destroy :create_delete_analytics_job

  configure_additional_ref [:company_id], 'DepsIncident', {manage_privileges: :manage_deps_additional_ref}
  
  # acts_as_xapian :texts => [:deps_number, :status, :facility_name, :incident_type, :lr_number, :manifest_number]
  alias_attribute :closed_by_id, :closed_by_uid

  STATUS_OPEN        = 'Open'
  STATUS_CLOSED      = 'Closed'
  STATUS_IN_PROGRESS = 'In-Progress'
  TYPE_SHORTAGE      = 'Shortage'
  TYPE_EXCESS        = 'Excess'
  TYPE_DAMAGED       = 'Damaged'
  
  
  DEPS_INCIDENT_TYPES = [TYPE_DAMAGED, TYPE_EXCESS, TYPE_SHORTAGE]

  LR_DEPS_INCIDENT_TYPES = [TYPE_SHORTAGE, TYPE_DAMAGED]

  validates_presence_of       :facility
  validates_presence_of       :incident_type
  validates_inclusion_of      :incident_type, :in => DEPS_INCIDENT_TYPES

  def trigger_analytics_job
    return unless Rails.application.config.analytics_enabled && needs_analytics_trigger?
    analytics_jobs.create!(shipx_cust_id: shipx_customer.try(:id), status: AnalyticsJob::OPEN, true_entity_type: 'DepsIncident')
    @analytics_job_triggered = true
  end

  def needs_analytics_trigger?
    Rails.application.config.analytics_enabled && !@analytics_job_triggered && shipx_customer.try(:analytics_enabled?) &&  [Rails.application.config.dwh.send(shipx_customer_id.to_s.to_sym).try(:[], :entities)].flatten.compact.include?("DepsIncident")
  end

  def create_delete_analytics_job
    return unless Rails.application.config.analytics_enabled && shipx_customer.try(:analytics_enabled?) && [Rails.application.config.dwh.send(shipx_customer_id.to_s.to_sym).try(:[], :entities_for_delete)].flatten.compact.include?("DepsIncident")
    AnalyticsJob.create(entity_id:self.id, entity_type: self.class.name, shipx_cust_id: shipx_customer.try(:id), status: AnalyticsJob::DELETE_OPEN, true_entity_type: 'DepsIncident')
  end


  def facility_name
    facility.try(:name)
  end

  def deps_number
    self.try(:id)
  end

  def company
    creator&.employed_by || get_current_user&.employed_by
  end

  def company_id
    company&.id
  end

  def shipx_customer
    @shipx_customer = lr.present? ? lr.shipx_customer : company&.shipx_customer
  end

  [:id, :name].each{|prop| define_method("shipx_customer_#{prop}") {shipx_customer&.send(prop) } }

  def closed?
  	status == DepsIncident::STATUS_CLOSED
  end 

  def open?
    status == DepsIncident::STATUS_OPEN
  end 

  def can_request_for_cof?(user)
  	user && user.has_privilege?(:can_request_cof) && self.lr.present? && (self.lr.delivered? || (self.lr.closed? & !self.lr.split?))
  end

  def can_close_deps?(user)
    user && user.has_privilege?(:can_close_deps)
  end

  def can_remove_hold?
    lr.present? && lr.hold_for_type(ConsignmentHold::HOLD_ON_DISCREPANCY).present? && lr.deps_incidents.map(&:closed?).all?
  end

  def can_resolve_by_split?
    open?  && lr.present? && !lr.delivered? && !lr.closed? && !lr.has_active_manifest? && ((is_shortage? && is_partial_shortage?) || (is_damaged? && is_partial_damaged?)) ||
    (open? && units.present? && lr.present? && !lr.delivered? && !lr.closed? && !lr.has_active_manifest? && ((is_shortage? && is_partial_shortage?) || (is_damaged? && is_partial_damaged?)) &&
      manifest.present? && manifest&.manifest_lrs.detect{|lr| lr.id == lr.id}.present? && manifest.manifest_lrs.detect{|lr| lr.id == lr.id}.unloaded_by_mobile == false && lr.display_package_items.size != 0)
  end

  def can_resolve_by_unload?
    open? && lr.present? && manifest.present? && (!lr.has_active_manifest? || lr.created?)  && !lr.delivered? && is_excess? && is_full_excess? && manifest.is_scan_complete?
  end

  def can_resolve_by_split_and_unload?
    open? && lr.present? && manifest.present? && (!lr.has_active_manifest? || lr.created?) && !lr.delivered? && is_excess? && is_partial_excess? && manifest.is_scan_complete?
  end

  def is_excess?
    incident_type == TYPE_EXCESS
  end

  def is_shortage?
    incident_type == TYPE_SHORTAGE
  end 

  def is_damaged?
    incident_type == TYPE_DAMAGED
  end 

  def is_partial_excess?
    lr.display_package_items.size != deps_incident_details.count
  end

  def is_full_excess?
    lr.display_package_items.size == deps_incident_details.count
  end

  def is_partial_shortage?
    lr.display_package_items.size != (units.presence || deps_incident_details.size.to_i)
  end

  def is_full_shortage?
    lr.display_package_items.size == deps_incident_details.count
  end

  def is_partial_damaged?
    lr.display_package_items.size != (units.presence || deps_incident_details.size.to_i)  
  end

  def deps_count
    units.presence || deps_incident_details.size
  end

  def package_count
    lr&.lr_contents&.inject(0){|sum,lc| sum + lc.units.to_f }
  end

  ["shortage", "excess", "damaged"].each{ |prop| define_method(prop) { self.send("is_#{prop}?") ? self.deps_count : 0 } }

  def facility_name_and_code
    @facility_name_code ||= facility.code.present? ? "#{facility.try(:name)} (#{facility.code})" : "#{facility.try(:name)}"
  end

  def facility_code
    @facility_code ||= facility.code
  end

  def lr_number
    @lr_number ||= lr.present? ? lr.try(:number) : ""
  end 

  def lr_status
    @lr_status ||= lr&.status
  end

  def manifest_status
    @manifest_status ||= manifest&.status
  end

  def manifest_number
    @manifest_number ||= manifest.present? ? manifest.try(:number) : ""
  end 

  def assigned_user_name
    @assigned_user_name ||= assigned_user.present? ? assigned_user.try(&:name) : ""
  end

  def creator_user_name
    @creator_user_name ||= creator&.name
  end

  def closed_by_user_name
    @closed_by_user_name ||= closed_by&.name
  end

  def assignable_users_list
    return [] unless facility.present?
    facility.users.select('users.name, users.id').collect {|u| [u.name, u.id ] }
  end

  def get_current_user
    return unless DepsIncident.respond_to?(:stamper_class) && DepsIncident.stamper_class.respond_to?(:stamper)
    User.find_by_id(DepsIncident.stamper_class.stamper) if DepsIncident.stamper_class.stamper.present?
  end

  def close_with_error_handling(attrs={}, current_location_facility_id=nil)
    begin
       close!(attrs, current_location_facility_id)
    rescue => e
       errors.clear
       errors.add(:base, e.message)
       false
     end
  end

  def close!(attrs={}, current_location_facility_id)
    raise ShipxException.new("DEPS is already Closed", self) if closed?
    current_user = get_current_user
    lr = current_user.find_consignment_by_number(attrs[:lr_id]) if attrs[:lr_id].present?
    raise ShipxException.new("LR #{attrs[:lr_id]} is not Valid", self) if attrs[:lr_id].present? && !lr.present?
    if can_close_deps?(current_user)
      DepsIncident.shipx_transaction do
        attrs["lr_id"] = lr.id if attrs[:lr_id].present?
        attrs["closed_by_uid"] = current_user.id if current_user.present?
        update_attributes!(attrs)
        lr.update_attributes!(current_location_facility_id: current_location_facility_id) if attrs[:lr_id].present? && lr.present? && current_location_facility_id.present?
        self.lr.hold_for_type(ConsignmentHold::HOLD_ON_DISCREPANCY).destroy if can_remove_hold? 
        self.lr.close_deps_general_event(self, current_user) if lr.present?
      end
    else
      false
    end
  end

  def self.reason_for_closing_list(company_id)
    CategoryCode.list_for("DEPSCloseReasonCode" , true, company_id)
  end

  def reason_for_deps_closing
    CategoryCode.find_by_id(reason_for_closing.presence).try(:name)
  end

  def add_lr_and_unload_lr_from_trip(split_lr)
    return unless manifest.present? && lr.present? && split_lr.present?
      DepsIncident.transaction do 
        split_lr.active_manifest.remove_lr(split_lr) if split_lr.active_manifest.present?
        manifest.add_lrs_with_exception([split_lr], self.manifest.origin_facility) 
        manifest.unload_lrs([split_lr], self.facility, nil, false, {}, nil, {}, false, false, nil, false, false)
      end 
  end

  def print_cof_xml
    scanned_packages = self  
    deps_methods = [:lr_id, :status, :manifest_id, :incident_type, :facility_id]

    _scanned_cof_proc = Proc.new do |op, rec|
      op[:builder].tag!('delivered_at',TranstechHelper.notify_date(rec.lr.delivered_at))
      op[:builder].tag!('total_units', rec.lr.lr_contents.sum(&:units))
      op[:builder].tag!('package_labels', rec.deps_incident_details.map(&:package_label))
   end
    _proc = Proc.new do |op, rec|
      scanned_packages.to_xml(builder: op[:builder],skip_instruct: true, only: {}, methods: deps_methods, include: {lr: {only: [:number, :summary, :delivered_at, :state, :lr_contents] } }, procs:[_scanned_cof_proc])
    end
    to_xml(skip_instruct: true, only: {}, methods: deps_methods, procs: [_proc], root: 'deps_incidents')
  end

  def generate_barcode_for_labels
    deps_incident_details.map {|deps| TranstechHelper.generate_barcode(barcode_base_name_for_label(deps.package_label), deps.package_label)}
  end

  def barcode_url_for_label(label)
    TranstechHelper.barcode_url(barcode_base_name_for_label(label))
  end

  def barcode_url
    TranstechHelper.barcode_url(barcode_base_name)
  end

  def barcode_base_name_for_label(label)
    "DEPS_#{label}"
  end

  def package_labels_with_barcode
    deps_incident_details.map do |deps_detail|
      [deps_detail.package_label, barcode_url_for_label(deps_detail.package_label)]
    end
  end

  def deps_labels_print_xml
    deps_methods = [:id, :status, :incident_type]
    _proc = Proc.new do |op, rec|
      package_labels_with_barcode.each do |number, barcode|
        label = op[:builder].tag!('label') do |label|
          label.tag!("number", number)
          label.tag!("barcode",barcode)
          label.tag!("incident_type", incident_type)
          label.tag!("deps_number", id)
          label.tag!('lr_number',rec.try(:lr).try(:number))
          label.tag!('trip_number', rec.try(:manifest).try(:number))
        end
      end
    end

    methods = [:number, :id, :lr_id, :manifest_id, :status, :barcode_url]
    to_xml(skip_instruct: true, only: {}, methods: deps_methods, root: 'deps_incidents', procs: [_proc])
  end

  def participants
    Array.new.tap do |array|
      array << {:role => :service_provider, :company_id => [shipx_customer_id, company_id].uniq.last }
    end
  end

  def create_general_event(attrs, user=nil, event_type=Event::GENERAL)
    emr_id = EventMasterRecord.find_by_entity_type_and_name(self.class.name, event_type).try(:id)
    return false if emr_id.blank?
    self.events.create!(:creator_id => user.try(:id),
                        :event_type => event_type,
                        :event_master_record_id => emr_id,
                        :occurred_at => attrs[:occurred_at].presence || Time.now,
                        :reported_by => attrs[:reported_by].presence || user.try(:name),
                        :event_location => attrs[:event_location].presence || user.try(:facility).try(:full_name),
                        :description => attrs[:description])
  end
  
end

# == Schema Information
#
# Table name: deps_incidents
#
#  id                 :integer          not null, primary key
#  facility_id        :integer
#  lr_id              :integer
#  manifest_id        :integer
#  incident_type      :string(50)
#  status             :string(255)
#  assigned_user_id   :integer
#  cof_requested      :boolean          default(FALSE)
#  cof_requested_date :datetime
#  closed_date        :datetime
#  closed_notes       :text
#  creator_id         :integer
#  updater_id         :integer
#  created_at         :datetime         not null
#  updated_at         :datetime         not null
#  additional_notes   :text
#  closing_notes      :text
#  units              :integer
#  unit_level_deps    :boolean
#  reason_for_closing :integer
#  closed_by_uid      :integer
#
# Indexes
#
#  index_deps_incidents_on_assigned_user_id  (assigned_user_id)
#  index_deps_incidents_on_facility_id       (facility_id)
#  index_deps_incidents_on_lr_id             (lr_id)
#  index_deps_incidents_on_manifest_id       (manifest_id)
#  index_deps_incidents_on_status            (status)
#
