class ManifestLr < ActiveRecord::Base
  # stampable
  
  STATUS_ADDED          = 'added'
  STATUS_BEING_LOADED   = 'being_loaded'
  STATUS_LOADED         = 'loaded'
  STATUS_BEING_UNLOADED = 'being_unloaded'
  STATUS_FORCE_LOAD     = 'Force Load'
  STATUS_UNLOADED       = 'unloaded'
  STATUS_DISPATCHED     = 'dispatched'
  STATUS_ATTEMPTED      = 'attempted'
  STATUS_UNLOADED_DELIVERED = 'delivered'
  STATUS_UNLOADED_DELIVERY_ATTEMPTED = 'deliver_attempt'
  STATUS_UNLOADED_WITH_ERROR = 'unload_error'
  ACTIVE_STATUS_LIST    = [STATUS_ADDED, STATUS_BEING_LOADED, STATUS_LOADED, STATUS_BEING_UNLOADED, STATUS_DISPATCHED, STATUS_ATTEMPTED]
  UNLOADABLE_STATUS     = [STATUS_BEING_LOADED, STATUS_LOADED, STATUS_BEING_UNLOADED, STATUS_DISPATCHED]

  UNLOADED_STATUS_LIST = [STATUS_UNLOADED, STATUS_UNLOADED_DELIVERY_ATTEMPTED, STATUS_UNLOADED_DELIVERED, STATUS_UNLOADED_WITH_ERROR]
  LOADED_STATUS_LIST   = [STATUS_ADDED, STATUS_BEING_LOADED, STATUS_LOADED]

  SCAN_STATUS_NOT_STARTED = "Not Started"
  SCAN_STATUS_IN_PROGRESS = "In Progress"
  SCAN_STATUS_COMPLETE    = "Complete"
  PURPOSE_FLAG_LINE_HAUL = 'L'
  PURPOSE_FLAG_PICKUP = 'P'
  PURPOSE_FLAG_DELIVERY = 'D'
  PURPOSE_FLAG_PICKUP_AND_DELIVERY = 'PD'

  belongs_to      :manifest
  belongs_to      :lr
  belongs_to      :loaded_at_facility,   :class_name => 'Facility'
  belongs_to      :unloaded_at_facility, :class_name => 'Facility'
  belongs_to      :loaded_by, :class_name => 'User'
  belongs_to      :sub_manifest
  has_many        :manifest_packages, dependent: :destroy
  #can be changed here 
  has_one :manifest_stop, ->(record) { where(transport_order_id: record.lr_id) }, through: :manifest, source: :manifest_stops, dependent: :destroy
  #old code
  # has_one         :manifest_stop,-> { where(proc {"transport_order_id = #{self.lr_id}"})}, through: :manifest, source: :manifest_stops, dependent: :destroy
  before_create   :set_purpose
  after_update    :update_return_lr, if: Proc.new{|m| m.status_previously_changed? && m.status.in?(UNLOADED_STATUS_LIST) && (m.lr.request_rto? || m.lr.return_reason_code.present?)}

  delegate        :number, :to => :manifest, :prefix => true

  # scope :added_or_being_loaded, where(status: [STATUS_ADDED, STATUS_BEING_LOADED])
  scope :added_or_being_loaded, -> { where(status: [STATUS_ADDED, STATUS_BEING_LOADED]) }
  scope :added_or_loaded, -> {where(status: [STATUS_ADDED, STATUS_BEING_LOADED, STATUS_LOADED])}
  scope :unloaded_or_being_unloaded, -> {where(status: [STATUS_BEING_UNLOADED, STATUS_UNLOADED, STATUS_UNLOADED_WITH_ERROR])}


  before_create :store_old_count
  after_create :update_challan_consignee_and_consignor

  def self.in_another_manifest?(lr_id, current_manifest_id)
    return if lr_id.blank? || current_manifest_id.blank?
    self.where(lr_id: lr_id).
                where('manifest_id != ?', current_manifest_id).
                where('status not in (?)', ManifestLr::UNLOADED_STATUS_LIST).exists?
  end

  def store_old_count
    @old_count =  manifest&.manifest_lrs&.count
  end

  def update_challan_consignee_and_consignor
    Rails.logger.info("inside compare_old_and_new_count")
    new_count = manifest&.manifest_lrs&.count
    Rails.logger.info("compare old count #{@old_count} new count #{new_count}")

    # update challan's consignee & consignor if lr added after challan creation
    if new_count > @old_count
      origin_id,destination_id = manifest.try(:determine_origin_and_destination)
      if manifest&.challan&.present? && origin_id.present? && destination_id.present?
        manifest&.challan&.update_consignor_and_consignee_address(origin_id,destination_id)
      end
    end
  end

  def update_return_lr
    return if lr.child_lrs.present?
    return_facility = Facility.find_by_id(lr.transport_order_extension.try(:return_facility_id)).presence || lr.consignor_address
    requires_child_for_return = lr.return_reason_code_reference_2 == "Yes"
    requires_charge_for_return = lr.return_reason_code_reference_1 == "No"
    lr.create_child_return_lr(return_facility, requires_charge_for_return, updater) if requires_child_for_return
  end

  def manifest_lane
    self.manifest&.lane
  end

  def unloaded?
    status == STATUS_UNLOADED || status == STATUS_UNLOADED_DELIVERED || status == STATUS_UNLOADED_DELIVERY_ATTEMPTED || status == STATUS_UNLOADED_WITH_ERROR
  end

  def added?
    status == STATUS_ADDED
  end

  def being_loaded?
    status == STATUS_BEING_LOADED
  end

  def being_unloaded?
    status == STATUS_BEING_UNLOADED
  end

  def loaded?
    status == STATUS_LOADED
  end

  def dispatched?
    status == STATUS_DISPATCHED
  end

  def cancelable?
    added? || loaded? || being_loaded?
  end

  def loaded_lr? # this returns true also if status is unloaded
    !added? && loaded_by_id.present?
  end

  alias :unloaded_lr? :unloaded?

  def added_at?(facility_id)
    loaded_at_facility_id == facility_id
  end

  def added_by
    creator
  end

  def added_at_location
    loaded_at_location
  end

  def unloaded_by
    updater
  end

  def unload_event
    FakeEvent.new(:description => "Unloaded from manifest #{manifest_number}", :creator => unloaded_by,
                   :event_type => Event::GENERAL, :entity_type => "ManifestLr", :reported_by => unloaded_by.try(:name),
                   :event_location => unloaded_at_location, event_location_facility_id: unloaded_at_facility_id, :occurred_at => unloaded_at, :created_at => updated_at)
  end

  def load_event
    FakeEvent.new(:description => "Loaded for manifest #{manifest_number}", :creator => loaded_by,
                   :event_type => Event::GENERAL, :entity_type => "ManifestLr", :reported_by => loaded_by.try(:name),
                   :event_location => loaded_at_location, event_location_facility_id: loaded_at_facility_id, :occurred_at => loaded_at, :created_at => loaded_at)
  end

  def self.already_added?(manifest_id, lr_id)
    find_by_manifest_id_and_lr_id(manifest_id, lr_id).present? ? true : false
  end

  def unload!(time=nil, facility_id=nil,unloaded_by_mobile=false)
    return if self.status == STATUS_UNLOADED_WITH_ERROR
    ManifestLr.transaction do 
      if !unloaded?
        time = Time.current if time.blank?
        facility = facility_id.presence && Facility.find(facility_id) || manifest.final_destination_facility
        if self.lr.delivered?
          status = STATUS_UNLOADED_DELIVERED
        elsif self.delivery_attempted?
          status = STATUS_UNLOADED_DELIVERY_ATTEMPTED
        else
          status = STATUS_UNLOADED
        end
        if status == STATUS_UNLOADED_DELIVERED
          unloaded_count = lr.contents&.map(&:units_delivered)&.compact&.sum
          damaged_count = lr.contents&.map(&:units_damaged)&.compact&.sum
          short_count = lr.contents&.map(&:units_short)&.compact&.sum
          self.update_attributes!(:status => status, :unloaded_by_mobile=> unloaded_by_mobile, :unloaded_at_facility_id => facility.try(:id), :unloaded_at_location => facility.try(:city_name),
                                 :unloaded_at => time, :units_unloaded => unloaded_count, :units_damaged => damaged_count, :units_short => short_count)
        else
          self.update_attributes!(:status => status, :unloaded_by_mobile=> unloaded_by_mobile, :unloaded_at_facility_id => facility.try(:id), :unloaded_at_location => facility.try(:city_name), :unloaded_at => time, :units_unloaded => lr.number_of_packages)
        end
      else
        raise ShipxException.new("Cannot unload Consignment from manifest", self)
      end
    end
  end

  def load!(time=nil, facility=nil, loading_user=nil,loaded_by_mobile=false)
    ManifestLr.transaction do 
      if added? || being_loaded? || being_unloaded?
        time = time.presence || Time.current
        facility = facility.presence || loaded_at_facility
        loading_user_id = loading_user.try(:id) || ManifestLr.try(:stamper_class).try(:stamper) || creator_id
        self.update_attributes!(:status => STATUS_LOADED, 
                                :loaded_at_facility_id => facility.try(:id), 
                                :loaded_at_location => facility.try(:city_name), 
                                :loaded_at => time, 
                                :loaded_by_id => loading_user_id,
                                :loaded_by_mobile => loaded_by_mobile)
      else
        raise ShipxException.new("Cannot load Consignment to manifest", self)
      end
    end
  end

  def undo_load!(undo_loading_user=nil)
    ManifestLr.transaction do 
      if loaded? || being_loaded?
        _loaded_at_location = loaded_at_location
        self.update_attributes!(:status => STATUS_ADDED, 
                                :loaded_at_facility_id => nil, 
                                :loaded_at_location => nil, 
                                :loaded_at => nil, 
                                :loaded_by_id => nil,
                                :loaded_by_mobile => nil)
        manifest_packages.delete_all
        manifest.create_general_event({creator_id: undo_loading_user.try(:id), reported_by: undo_loading_user.try(:name), description: "Undo loading Lr##{lr.try(:number)}"})
      else
        raise ShipxException.new("Cannot undo loaded Consignment to manifest", self)
      end
    end
  end

  def sub_manifest_number
    sub_manifest.try(:display_number)
  end

  def update_loading_status_by_packages!(loaded_at_facility, loaded_by_user,loaded_by_mobile = false, create_event=true)
    return unless added? || being_loaded?
    if package_load_complete?
      load!(Time.current, loaded_at_facility, loaded_by_user,loaded_by_mobile)
      check_to_record_load_event(loaded_at_facility.name, Time.current) if create_event
    elsif manifest_packages.present?
      update_attributes!(status: STATUS_BEING_LOADED, loaded_by_mobile: loaded_by_mobile) unless being_loaded?
    end
  end

  def check_to_record_load_event(loaded_at_location, load_time)
    enterable_mlrs_statuses  = manifest.manifest_lrs.
                                 includes(:sub_manifest).
                                 select{ |a| a.sub_manifest.entry_facility_id == entry_facility_id}.
                                 compact.map(&:status).uniq

    record_load_event_for_manifest(loaded_at_location, load_time) if enterable_mlrs_statuses.size == 1 && 
                                                                       enterable_mlrs_statuses.first == STATUS_LOADED
  end

  def record_load_event_for_manifest(loaded_at_location, load_time)
    self.manifest.events.create!(:event_master_record_id => EventMasterRecord.find_by_entity_type_and_name(self.manifest.class.name, Event::GENERAL).try(:id),
                             :occurred_at => load_time.presence || Time.current,
                             :event_location => loaded_at_location,
                             #:reported_by => stamper?,
                             :description => "Loaded at #{loaded_at_location}"
                            )
  end

  def update_unloading_status_by_package!(unloaded_at_facility, user, unloaded_by_mobile=false, create_event=true, unload_with_error=false)
    return if ((added? && !manifest.is_out_for_pickup?) || unloaded?) && create_event
    _pickedup_thru = unloaded_by_mobile ? 'Mobile2App' : nil
    if package_unload_complete?
      ManifestLr.transaction do
        lr.record_pickup_and_save(user, {loading_finished_at: (Time.now) - 1.minute, pickedup_through: _pickedup_thru}) if manifest.is_out_for_pickup? && !lr.pickup_recorded? 
        unload!(Time.current, unloaded_at_facility,unloaded_by_mobile)
        self.manifest.send(:update_current_loc_on_unload, self.lr, unloaded_at_facility, Time.current)
        self.manifest.try(:creation_of_unload_events_for_lr,self.lr, user, time = Time.current, unloaded_at_facility)
        lr.creation_of_reached_delivery_branch_event(user, Time.current, unloaded_at_facility) if lr.is_a?(Lr) && lr.unloaded_at_delivery_branch?
        manifest = self.manifest
        if SidekiqWorker.is_worker_active?(RecordPlannedStopArrivalAttributesWorker)
          Rails.logger.info("Sidekiq active - queuing RecordPlannedStopArrivalWorker")
          RecordPlannedStopArrivalAttributesWorker.perform_async(manifest.id, unloaded_at_facility.id, unloaded_at_facility.class, Time.current, nil, nil)
        else
          Rails.logger.info("Sidekiq inactive - using Delayed Job for record_planned_stop_arrival_attributes")
          self.manifest.send_later(:record_planned_stop_arrival_attributes, unloaded_at_facility, Time.current, nil)
        end
        check_to_record_unload_event(unloaded_at_facility.name, unloaded_at) if create_event
      end
    elsif unload_with_error == true
      if !package_unload_complete?
        if manifest_packages.present?
          _unloaded_units = manifest_packages.where("unloaded_at is not null").count
          _shortage = lr.number_of_packages - _unloaded_units
          update_attributes!(:status => STATUS_UNLOADED_WITH_ERROR, :unloaded_by_mobile=> true, :unloaded_at_facility_id => unloaded_at_facility.try(:id), :unloaded_at_location => unloaded_at_facility.try(:city_name),
                            :unloaded_at => Time.now, :units_unloaded => _unloaded_units, :units_short => _shortage)
        else
          update_attributes!(:status => STATUS_UNLOADED_WITH_ERROR, :unloaded_by_mobile=> true, :unloaded_at_facility_id => unloaded_at_facility.try(:id), :unloaded_at_location => unloaded_at_facility.try(:city_name), :unloaded_at => Time.now)
        end
      end
      self.lr.update_attributes!(current_location_facility_id: unloaded_at_facility.try(:id))
      self.manifest.try(:creation_of_unload_events_for_lr,self.lr, user, time = Time.current, unloaded_at_facility)
      if SidekiqWorker.is_worker_active?(RecordPlannedStopArrivalAttributesWorker)
        Rails.logger.info("Sidekiq active - queuing RecordPlannedStopArrivalWorker")
        RecordPlannedStopArrivalAttributesWorker.perform_async(manifest.id, unloaded_at_facility.id, unloaded_at_facility.class, Time.current, nil, nil)
      else
        Rails.logger.info("Sidekiq inactive - using Delayed Job for record_planned_stop_arrival_attributes")
        self.manifest.send_later(:record_planned_stop_arrival_attributes, unloaded_at_facility, Time.current, nil)
      end
      check_to_record_unload_event(unloaded_at_facility.name, unloaded_at) if create_event
    elsif manifest_packages.size == 0
      unless manifest.is_out_for_pickup?
        self.update_attributes!(:status => STATUS_ADDED,:loaded_by_mobile => false, :unloaded_by_mobile => false, :loaded_at_facility_id => nil, :loaded_at_location => nil, :loaded_at => nil) unless dispatched?
      end
    elsif manifest_packages.map(&:unloading_facility_id).compact.blank?
      update_attributes!(status: STATUS_BEING_LOADED) unless being_loaded? || package_load_complete?      
    else
      update_attributes!(status: STATUS_BEING_UNLOADED) if !being_unloaded?
    end
  end

  def check_to_record_unload_event(unloaded_at_location, unload_time)
    exitable_mlrs_statuses = manifest.manifest_lrs.
                               includes(:sub_manifest).
                               select{ |a| a.sub_manifest.exit_facility_id == exit_facility_id }.
                               compact.map(&:status).uniq

    record_unload_event_for_manifest(unloaded_at_location, unload_time) if exitable_mlrs_statuses.size == 1 && 
                                                                            (exitable_mlrs_statuses.first == STATUS_UNLOADED || exitable_mlrs_statuses.first == STATUS_UNLOADED_WITH_ERROR)

  end

  def record_unload_event_for_manifest(unloaded_at_location, unload_time)
    self.manifest.events.create!(:event_master_record_id => EventMasterRecord.find_by_entity_type_and_name(self.manifest.class.name, Event::GENERAL).try(:id),
                             :occurred_at => unload_time.presence || Time.current,
                             :event_location => unloaded_at_location,
                             #:reported_by => stamper?,
                             :description => "Unloaded at #{unloaded_at_location}"
                            )
  end

  def package_unload_complete?
    (lr.package_labels.map(&:first).sort == manifest_packages.where("unloaded_at IS NOT NULL").map(&:label).sort) && (lr.display_package_items.blank? || lr.display_package_items.size == lr.number_of_package_labels)
  end

  def package_load_complete?
    (lr.package_labels.map(&:first).sort == manifest_packages.where("loaded_at IS NOT NULL").map(&:label).sort) && (lr.display_package_items.blank? || lr.display_package_items.size == lr.number_of_package_labels)
  end

  def package_unload_status
    case status
    when STATUS_ADDED, STATUS_BEING_LOADED, STATUS_LOADED, STATUS_DISPATCHED
      SCAN_STATUS_NOT_STARTED
    when STATUS_BEING_UNLOADED
      package_unload_complete? ? SCAN_STATUS_COMPLETE : SCAN_STATUS_IN_PROGRESS
    when STATUS_UNLOADED
      SCAN_STATUS_COMPLETE
    end
  end

  def entry_facility_id
    sub_manifest.try(:entry_facility_id)
  end

  def exit_facility_id
    sub_manifest.try(:exit_facility_id)
  end

  def pickup?
    manifest&.pickup?
  end

  def manifest_lr_pickup?
    purpose == PURPOSE_FLAG_PICKUP
  end

  def delivery?
    manifest&.delivery?
  end

  def line_haul?
    manifest&.line_haul?
  end

  def load_packages_by_scan(label, lr_pkgs, facility, user, m_pkgs=manifest_packages)
    labels = lr_pkgs.include?(label) ? [label] : (lr.try(:number) == label) ? lr.package_labels.map(&:first) : []
    labels.each do |label|
      manifest_package = m_pkgs.detect{|mpkg| (mpkg.manifest_lr_id == self.id) && (mpkg.label == label)}.presence || manifest_packages.create!(label: label)
      manifest_package.update_attributes!(loaded_at: Time.current, loader_id: user.id, loading_facility_id: facility.try(:id))
    end
  end

  def unload_packages_by_scan(label, lr_pkgs, sp_facility_id, user, m_pkgs=manifest_packages)
    labels = lr_pkgs.include?(label) ? [label] : (lr.try(:number) == label) ? lr.package_labels.map(&:first) : []
    facility = get_unload_facility_for(sp_facility_id)
    labels.each do |label|
      manifest_package = m_pkgs.detect{|mpkg| (mpkg.manifest_lr_id == self.id) && (mpkg.label == label)}
      if LOADED_STATUS_LIST.include?(self.status) && manifest_package.try(:loading_facility_id) == facility.try(:id) && sub_manifest.try(:entry_facility_id) == facility.try(:id) && !manifest.is_out_for_pickup?
        manifest_package.destroy 
      else
        manifest_package ||= manifest_packages.create!(label: label)
        manifest_package.update_attributes!(unloaded_at: Time.current, unloader_id: user.id, unloading_facility_id: facility.try(:id))
      end
    end
  end

  def get_unload_facility_for(sp_facility_id)
    (loaded_at_facility_id.present? && (loaded_at.present? && loaded_at_facility_id == sp_facility_id) || manifest_packages.map(&:loading_facility_id).try(:flatten).try(:compact).uniq.include?(sp_facility_id)) ? sub_manifest.entry_facility : sub_manifest.exit_facility
  end

  def otp_required?
    delivery? && lr.otp_mandatory && lr.consignee_phone.present?
  end

  def generate_otp
    return unless otp_required?
    Otp.manage_otp(self, lr.consignee_phone, nil, 'consignment_delivery_otp_template', 6, 'DELIVERY_LR', 24.hours )
  end

  def hashed_otp
    return nil unless otp_required?
    return nil unless otp.present?
    @hashed_otp = Digest::SHA1.hexdigest(otp)
  end

  def otp
    return nil unless otp_required?
    @otp ||= Otp.get_otp(lr.consignee_phone, self, 'DELIVERY_LR')&.otp
  end

  def otp_sms_attributes(otp_tag)
    # Someday we might pass different attributes based on tag. For today, there is just one.
    {consignment_number: lr.number, consignor_name: lr.consignor_name, consignor_company_name: lr.consignor_company_name}
  end

  def marked_as_direct_delivery?
    sub_manifest&.marked_as_direct_delvery?
  end

  private

  def set_purpose
    self.purpose = manifest_lane&.manifest_lr_purpose(manifest, lr)
  end
 
end

# == Schema Information
#
# Table name: manifest_lrs
#
#  id                              :integer          not null, primary key
#  manifest_id                     :integer
#  lr_id                           :integer
#  status                          :string(15)
#  loaded_at_location              :string(50)
#  unloaded_at_location            :string(50)
#  loaded_at_facility_id           :integer
#  unloaded_at_facility_id         :integer
#  loaded_at                       :datetime
#  unloaded_at                     :datetime
#  created_at                      :datetime
#  updated_at                      :datetime
#  creator_id                      :integer
#  updater_id                      :integer
#  pickup_stop_sequence            :integer
#  drop_stop_sequence              :integer
#  loaded_by_id                    :integer
#  sub_manifest_id                 :integer
#  units_unloaded                  :integer
#  units_damaged                   :integer
#  units_short                     :integer
#  dispatched_at                   :datetime
#  loaded_by_mobile                :boolean          default(FALSE)
#  unloaded_by_mobile              :boolean          default(FALSE)
#  purpose                         :string(5)
#  delivery_attempted              :boolean          default(FALSE)
#  delivery_attempt_reason_code_id :integer
#
# Indexes
#
#  index_manifest_lrs_on_lr_id                  (lr_id)
#  index_manifest_lrs_on_manifest_id_and_lr_id  (manifest_id,lr_id)
#  index_manifest_lrs_on_sub_manifest_id        (sub_manifest_id)
#
