# == Schema Information
#
# Table name: coordinate_pairs
#
#  id                                         :integer          not null, primary key
#  name                                       :string(255)
#  service_provider_id                        :integer
#  origin_coordinate_id                       :integer
#  destination_coordinate_id                  :integer
#  created_at                                 :datetime
#  updated_at                                 :datetime
#  type                                       :string(20)
#  map_distance                               :decimal(12, 3)
#  origin_region_radius                       :integer
#  destination_region_radius                  :integer
#  should_consider_enroute_locations_old_flag :boolean          default(TRUE)
#  customer_contract_id                       :integer
#  creator_company_id                         :integer
#  enroute_location_type                      :string(30)
#  is_service_lane                            :boolean          default(TRUE)
#  is_operation_lane                          :boolean          default(TRUE)
#  any_location_in_origin_city                :boolean          default(FALSE)
#  any_location_in_origin_state               :boolean          default(FALSE)
#  any_location_in_destination_city           :boolean          default(FALSE)
#  any_location_in_destination_state          :boolean          default(FALSE)
#  is_contract_lane                           :boolean
#  is_pickup_lane                             :boolean
#  is_delivery_lane                           :boolean
#  is_line_haul_lane                          :boolean
#  is_outsourced_delivery_lane                :boolean          default(FALSE)
#  is_planner_lane                            :boolean          default(FALSE)
#  trip_level_billing                         :boolean          default(FALSE)
#  consider_permit_hold                       :string(1)
#  shipper_id                                 :integer
#  trip_settlement_required                   :boolean          default(FALSE)
#  origin_city                                :string(50)
#  origin_state                               :string(50)
#  destination_city                           :string(50)
#  destination_state                          :string(50)
#  lane_priority                              :string(32)
#  consider_draft_lr                          :string(255)      default("N")
#  is_round_trip                              :boolean
#  operate_from_pickup_location               :boolean          default(TRUE)
#
# Indexes
#
#  index_coordinate_pairs_on_customer_contract_id  (customer_contract_id)
#  index_coordinate_pairs_on_service_provider_id   (service_provider_id)
#

module Lanes2Helper
  def print_radius(radius)
    radius.blank? ? '--' : "#{radius} Kms"
  end

  def show_create_manifest_if_required(lane)
    if current_user.try(:can_create_manifest?, lane)
      facebox_link_to('create trip', :url => new_manifest_path(:lane_id => lane.id), :method => :get)
    else
      safe_br
    end
  end

  def origin_company_and_facility_name(lane)
    if lane.origin.is_a?(Facility) && lane.origin.company_id != @current_company.id
      lane.origin_company_and_facility_name
    else
      lane.origin_name
    end
  end

  def destination_company_and_facility_name(lane)
    if lane.destination.is_a?(Facility) && lane.destination.company_id != @current_company.id
      lane.destination_company_and_facility_name
    else
      lane.destination_name
    end
  end

  def setup_lane(lane)
    lane.tap { |lane|
     lane.build_static_route if lane.static_route.blank?
    }
  end

  def add_stop_sequence(form)
    form.fields_for :stop_sequences, form.object.stop_sequences.build, :child_index => 'NEW_RECORD' do |s|
      link_to_function '+ add stop', "$('#stop_sequence_table').append('#{escape_javascript(render(partial: 'stop_sequence', locals: { s: s }))}');"
    end
  end

  def get_the_audit_type(type)
    if type == 'CoordinatePair'
      "Lane"
    elsif type == 'LaneService'
      "Service"
    elsif type == "StopSequence"
      "Stop Sequence"
    elsif type == "LaneAddnlAttr"
        "Additional Attribute"
    end
  end

  def lane_type_list
    ["Branches", "Hubs", "Vendors", "Customers"]
  end

  def disable_if_customer_lane(lane)
    if lane.customer_lane?
      {:disabled => lane.customer_lane? }
    else
      {}
    end
  end

  def print_stop_schedule_column(stop_schedule)
    if stop_schedule.present?
      content_tag(:td, "#{stop_schedule.arrival_time}-#{stop_schedule.departure_time}")
    end
  end

  def is_operation_type?
    @lane_type == Lane::OPERATION
  end

  def is_service_type?
    @lane_type == Lane::SERVICE
  end

  def is_contract_type?
    @lane_type == Lane::CONTRACT
  end

  #-- to get the name of the provided service option with the id
  def default_manifest_service_option_list(lane_id)
      provided_service_option_id = @service_provider.default_manifest_service_option_id(lane_id)
      pso = ProvidedServiceOption.find_by_id provided_service_option_id
      if pso.present?
         list = [pso.name,pso.id]
      else
        list = []
      end
  end

  def add_lane_truck_transit_link(form)
    position =  'append'
    element  =  'lane_truck_type_table'
    form.fields_for :lane_truck_types, @lane_service.lane_truck_types.build, :child_index => 'NEW_RECORD' do |content_form|
      link_to_function '+ add', "$('##{element}').#{position}('#{escape_javascript(render(partial: '/lanes2/added_truck_type_transit_time', locals: { content_form: content_form}))}');", id: 'add_item_button', :data => { :foo => render(partial: '/lanes2/added_truck_type_transit_time', locals: { content_form: content_form})}
    end
  end

  def lane_truck_type_id_if_not_new(lane_truck_type)
    lane_truck_type.new_record? ? "" : "id=lane_truck_type#{lane_truck_type.id}"
  end
end
