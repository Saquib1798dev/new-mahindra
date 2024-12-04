puts 'inside vehicle request'
class VehicleRequest < ActiveForm
  puts 'outside vehicle request'

  MAX_NUMBER_OF_LINES = 5

  HEADER_ATTRIBUTES       = [:origin_facility_id, :consignor_company_id, :consignor_company_name, :consignor_user_id, :ready_for_pickup_at, 
                             :requester_company_name, :requester_company_id, :is_mediator, 
                             :origin_input, :pickup_area, :origin_city_id, :origin_address_line3, :origin_state, :origin_pin]

  LINE_ATTRIBUTES_MANDTRY = [:destination_input, :delivery_area, 
                             :number_of_trucks_required, :truck_category_id, 
                             :consignment_content_description, :consignment_content_unit_type]

  OTHER_LINE_ATTRIBUTES   = [:destination_city_id, :destination_address_line3, :destination_state, :destination_pin, :additional_notes]

  LINE_ATTRIBUTES    = LINE_ATTRIBUTES_MANDTRY + OTHER_LINE_ATTRIBUTES
  ATTRIBUTES         = HEADER_ATTRIBUTES + (1..MAX_NUMBER_OF_LINES).map{|i| LINE_ATTRIBUTES.map{|attr| (attr.to_s + "_#{i}").to_sym}}.flatten

  attr_accessor   *ATTRIBUTES

  validates_presence_of :ready_for_pickup_at
  validates_presence_of :consignor_company_id, :origin_facility_id, :if => Proc.new { |x| x.is_mediator.to_s != "true" }
  validates_presence_of :requester_company_id, :origin_input, :pickup_area, :if => Proc.new { |x| x.is_mediator.to_s == "true" }
  validate              :valid_line_level_data
  validate              :set_ids_to_numeric

  def create_requests(current_user)
    dummy_request = Quote.new(:consignor_company_id => consignor_company_id,
                              :origin_facility_id => origin_facility_id,
                              :requester_id => requester_company_id,
                              :consignor_user_id => consignor_user_id,
                              :ready_for_pickup_at => ready_for_pickup_at,
                              :origin_input => origin_input,
                              :o_city_id => origin_city_id,
                              :pickup_area => pickup_area,
                              :attr_origin_address_line3 => origin_address_line3,
                              :attr_origin_state => origin_state,
                              :attr_origin_pin => origin_pin
                              )
    Request.transaction do
      (1..MAX_NUMBER_OF_LINES).each do |line_no|
        if any_data_present_for_line(line_no)
          r = dummy_request.dup
          r.ready_for_pickup_at = dummy_request.ready_for_pickup_at
  
          r.mediator_id = current_user.employed_by_id if is_mediator.to_s == 'true'

          r.destination_input = send "destination_input_#{line_no}"
          r.d_city_id = send "destination_city_id_#{line_no}"
          r.delivery_area = send "delivery_area_#{line_no}"
          r.attr_destination_address_line3 = send "destination_address_line3_#{line_no}"
          r.attr_destination_state = send "destination_state_#{line_no}"
          r.attr_destination_pin = send "destination_pin_#{line_no}"
          r.number_of_trucks_required = send "number_of_trucks_required_#{line_no}"
          r.truck_category_id = send "truck_category_id_#{line_no}"
          r.service_option_id = current_user.company.default_ftl_provided_service_option.try(:service_option_id)
          r.truck_size_id = r.truck_category.truck_size_id
          r.truck_type_id = r.truck_category.truck_type_id
          r.additional_notes = send "additional_notes_#{line_no}"
  
          c = r.consignment_contents.build
          c.description = send "consignment_content_description_#{line_no}"
          c.unit_type = send "consignment_content_unit_type_#{line_no}"
          c.units = 1
  
          r.current_user = current_user

          if current_user.employed_by.is_a?(ServiceProvider) && !current_user.employed_by.is_mediator?
            r.is_service_provider_created_request = true 
            r.pickup_request_transporter_id = current_user.employed_by
            r.consignor_name = r.display_consignor_name
          end
          r.weight_measure = Request::TONNES
          r.weight = r.truck_category.max_weight
          r.is_full_load = true

          flag = r.save!
          unless flag
            errors.add(:base, "Line #{line_no}: #{r.errors.full_messages.join(", ")}") 
            return flag
          end
        end
      end
    end
  end

  private
  def valid_line_level_data
    data_present_on_any_line = false
    (1..MAX_NUMBER_OF_LINES).each do |line_no|
      data_present_on_any_line = validate_line(line_no) || data_present_on_any_line
    end

    unless data_present_on_any_line
      errors.add(:base, "No requests to create")
    end
  end

  def validate_line(line_no)
    data_present = false
    if any_data_present_for_line(line_no)
      data_present = true
      LINE_ATTRIBUTES_MANDTRY.each { |attr| check_line_attr_for_mandatory(attr, line_no) }
    end
    data_present
  end

  def any_data_present_for_line(line_no)
    data_check_list = [:destination_input, :delivery_area]
    (LINE_ATTRIBUTES.map{|attr| send "#{attr}_#{line_no}".to_sym if data_check_list.include?(attr)}.compact.uniq - [""]).present?
  end

  def check_line_attr_for_mandatory(attr, line_no)
    if (send "#{attr}_#{line_no}".to_sym).blank?
      errors.add(:base, "Please enter #{attr.to_s.titleize} on line #{line_no}")
    end
  end

  def set_ids_to_numeric
    [:consignor_company_id, :origin_facility_id, :requester_company_id].each do |attr|
      curr_value = self.send(attr)
      self.send("#{attr}=", curr_value.to_i) if curr_value.present?
    end

    (1..MAX_NUMBER_OF_LINES).each do |line_no|
      self.send("truck_category_id_#{line_no}=", self.send("truck_category_id_#{line_no}").to_i) if self.send("truck_category_id_#{line_no}").present?
    end
  end
end
