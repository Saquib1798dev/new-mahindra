class SubscribedVehicle < ActiveRecord::Base
  # stampable
  include CommonTaskEventCreation
  belongs_to :company
  belongs_to :vehicle
  belongs_to :last_inspected, :foreign_key => 'last_inspected_by', :class_name => 'User'
  has_many               :holds, as: :entityable, dependent: :destroy
  has_many               :events, as: :eventable, dependent: :destroy
  has_many               :ct_tasks, class_name: "Ct::Task", as: :trackable, dependent: :destroy

  validates_presence_of     :company_id, :vehicle_id
  validates_uniqueness_of   :vehicle_id, :scope => [:company_id], :message => '^Vehicle already created'

  after_commit            :reindex_vehicle

  def reindex_vehicle
    begin
      vehicle.try(:xapian_mark_needs_index) unless vehicle.blank? || vehicle.destroyed?
    rescue => e
      # do nothing
    end
  end

  def rejected?
    last_inspected_status == 'Rejected'
  end

  def name
    vehicle.try(:registration_number)
  end

  def inspection_status
    return 'NA' if last_inspected_status.blank?
    self.rejected? ? 'Failed' : 'Active'
  end

  def hold_status
    self.holds.map(&:hold_type).map(&:hold_type).flatten.compact.uniq.sort.join(", ") if self.holds.present?
  end

  def load_status
    challans = Challan.where(:vehicle_id => vehicle_id, :shipper_id => company_id).where("state NOT IN ('#{TransportOrder::DELIVERED}', '#{TransportOrder::CANCELED}')")
    challans_status_map = challans.map(&:state).uniq
    status = challans_status_map.blank? ? "Unassigned" : 
      (challans_status_map.include?(TransportOrder::DISPATCHED) ? "In-Transit" : "Assigned")
  end

  def register_vehicle
    vehicle_availability = vehicle.try(:vehicle_availability)
    return true unless vehicle_availability.present? && vehicle_availability.status == VehicleAvailability::PENDING_REGISTRATION
    vehicle_availability.update_attributes(status: VehicleAvailability::VEHICLE_REGISTERED)
  end

  def create_general_event(attrs, event_type = Event::GENERAL)
    emr_id = EventMasterRecord.find_by_entity_type_and_name(self.class.name, event_type).try(:id)
    return false if emr_id.blank?
    self.events.create!(:creator_id => attrs[:creator_id],
                        :event_type => event_type,
                        :event_master_record_id => emr_id,
                        :occurred_at => attrs[:occurred_at].presence || Time.now,
                        :description => attrs[:description])
  end

  def all_attachments
      vehicle.attachments + availability_attachments
   end
  
  def availability_attachments
    return [] unless vehicle&.vehicle_availability.present?
    vehicle.vehicle_availability.attachments.where(shipx_customer_id: company_id).where("created_at >= ?", 90.days.ago.beginning_of_day).preload(:creator).all
  end

end

# == Schema Information
#
# Table name: subscribed_vehicles
#
#  id                    :integer          not null, primary key
#  company_id            :integer
#  vehicle_id            :integer
#  creator_id            :integer
#  updater_id            :integer
#  created_at            :datetime
#  updated_at            :datetime
#  last_inspected_by     :string(255)
#  last_inspected_at     :datetime
#  last_inspected_status :string(255)
#  last_inspected_lat    :string(255)
#  last_inspected_lng    :string(255)
#
