class ServicedState < ActiveRecord::Base
  # NOTE serviced_state is only in context of full truck service.
  SERVICE_TYPE_FULL             = "full"
  SERVICE_TYPE_ONLY_LANE_CITIES = "only_lane_cities"
  SERVICE_TYPE_NA               = "not_applicable"
  SERVICE_TYPE_ONLY_PICKUP      = "only_pickup"
  SERVICE_TYPE_ONLY_DELIVERY    = "only_delivery"
  SERVICE_TYPE_VALUES           = [ SERVICE_TYPE_FULL, SERVICE_TYPE_ONLY_LANE_CITIES, SERVICE_TYPE_NA, SERVICE_TYPE_ONLY_PICKUP, SERVICE_TYPE_ONLY_DELIVERY ]
  
  attr_accessor                 :name
  belongs_to                    :service_provider
  belongs_to                    :state
  has_many                      :serviced_state_calendars, :dependent => :destroy
  validates_inclusion_of        :service_type,        :in => SERVICE_TYPE_VALUES
  validates_presence_of         :service_provider_id, :state_id
  accepts_nested_attributes_for :serviced_state_calendars, :allow_destroy => true, :reject_if => proc { |attrs| attrs['provided_service_option_id'].blank? || (attrs['pickup_calendar_id'].blank? && attrs['delivery_calendar_id'].blank?)}

  def name
    state.name
  end

  def full_service?
    service_type == SERVICE_TYPE_FULL
  end

  def only_lane_cities?
    service_type == SERVICE_TYPE_ONLY_LANE_CITIES
  end

  def no_service?
    service_type == SERVICE_TYPE_NA
  end

  def displayable_service_type
    if !new_record?
      if service_type == SERVICE_TYPE_FULL
        return "Full service"
      elsif service_type == SERVICE_TYPE_ONLY_PICKUP
        return "Only Pickup"
      elsif service_type == SERVICE_TYPE_ONLY_DELIVERY
        return "Only Delivery"
      end
    end
    return "No service"
  end

  def pickup_calendar(pso_id=nil)
    serviced_state_calendars.where(provided_service_option_id: pso_id).first.try(:pickup_calendar)
  end

  def delivery_calendar(pso_id=nil)
    serviced_state_calendars.where(provided_service_option_id: pso_id).first.try(:delivery_calendar)
  end
end

# == Schema Information
#
# Table name: serviced_states
#
#  id                  :integer          not null, primary key
#  service_provider_id :integer
#  state_id            :integer
#  service_type        :string(20)
#
# Indexes
#
#  index_serviced_states_on_service_provider_id  (service_provider_id)
#  index_serviced_states_on_state_id             (state_id)
#
