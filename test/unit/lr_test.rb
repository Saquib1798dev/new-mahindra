require File.dirname(__FILE__) + '/../test_helper'

class LrTest < ActiveSupport::TestCase
  test "should be invalid without number" do
    assert_no_difference 'Lr.count' do
      u = Lr.new(valid_lr_attributes.except(:number))
      assert u.invalid?
      assert !u.save
      assert u.errors.on(:number)
    end
  end

  pending_test "should create a valid LR" do
    assert_difference 'Lr.count' do
      u = Lr.new(valid_lr_attributes)
      assert u.save!
      assert u.valid?
      assert u.errors.empty?
    end
  end

  private
  def valid_lr_attributes(options={})
    {
     :number =>"LR1234",
     :serving_facility_at_origin => Facility.first,
     :serving_facility_at_destination => Facility.first,
     :quote => valid_quote,
     :lr_contents_attributes => {"0" =>
       {:is_delivered => 'true', :unit_type => "Cartons", :units => "10", :height => "10", :uom => "cms", :product_name => "garments", :length => "10", :width => "10"}
       }
     }.merge(options)
  end

  def valid_quote
    Quote.create(
      :is_full_load => "false",
      :origin_input => "Bangalore, Karnataka",
      :pickup_area => "Jayanagar 5th Block [560025]",
      :destination_input => "Bhopal, Madhya Pradesh",
      :delivery_area => "MP Nagar [462001]",
      :weight => "499",
      :weight_measure => "Kgs",
      :consignment_value => "10000",
      :consignment_contents_attributes => {"0" => 
          {:unit_type => "Cartons", :units => "10", :height => "10", :dimensional_uom => "cms", :description => "garments", :length => "10", :width => "10"}
      },
      :payment_mode => "prepaid",
      :mode => "ROAD",
      :status => "PROCESSING",
      :shipper => Shipper.first
    )
  end

end

# == Schema Information
#
# Table name: transport_orders
#
#  id                                   :integer(4)      not null, primary key
#  number                               :string(50)
#  is_full_load                         :boolean(1)
#  notes                                :text
#  response_id                          :integer(4)
#  service_provider_pickup_contact_id   :integer(4)
#  service_provider_delivery_contact_id :integer(4)
#  vehicle_id                           :integer(4)
#  driver1_id                           :integer(4)
#  driver2_id                           :integer(4)
#  loading_supervisor_id                :integer(4)
#  pickup_reported_by                   :string(100)
#  vehicle_arrived_at                   :datetime
#  loading_finished_at                  :datetime
#  pickup_notes                         :text
#  pickup_location                      :string(100)
#  delivered_by_driver_id               :integer(4)
#  delivered_by_vehicle_id              :integer(4)
#  delivered_at_location                :string(100)
#  is_damaged                           :boolean(1)
#  is_shortage                          :boolean(1)
#  delivery_notes                       :text
#  delivered_to_contact_name            :string(100)
#  delivery_reported_by                 :string(100)
#  delivered_at                         :datetime
#  vehicle_arrived_at_destination_at    :datetime
#  creator_id                           :integer(4)
#  updater_id                           :integer(4)
#  created_at                           :datetime
#  updated_at                           :datetime
#  request_id                           :integer(4)
#  state                                :string(20)
#  consignor_address_id                 :integer(4)
#  consignee_address_id                 :integer(4)
#  is_pickup_from_door                  :boolean(1)
#  is_drop_to_door                      :boolean(1)
#  weight                               :float
#  weight_measure                       :string(255)
#  payment_mode                         :string(255)
#  truck_category_id                    :integer(4)
#  serving_facility_at_origin_id        :integer(4)
#  serving_facility_at_destination_id   :integer(4)
#  base_charge                          :float
#  gc_or_lr_charge                      :float
#  service_charge                       :float
#  total_charge                         :float
#  service_provider_id                  :integer(4)
#  distance                             :float
#  consignor_company_id                 :integer(4)
#  consignor_company_name               :string(150)
#  consignor_address_line1              :string(100)
#  consignor_address_line2              :string(100)
#  consignor_city                       :string(50)
#  consignor_state                      :string(30)
#  consignor_pin                        :string(8)
#  consignor_name                       :string(100)
#  consignor_email                      :string(50)
#  consignor_phone                      :string(20)
#  consignee_company_id                 :integer(4)
#  consignee_company_name               :string(150)
#  consignee_address_line1              :string(100)
#  consignee_address_line2              :string(100)
#  consignee_city                       :string(50)
#  consignee_state                      :string(30)
#  consignee_pin                        :string(8)
#  consignee_name                       :string(100)
#  consignee_email                      :string(50)
#  consignee_phone                      :string(20)
#  shipper_id                           :integer(4)
#  consignor_address_line3              :string(50)
#  consignee_address_line3              :string(50)
#  is_pickup_recorded                   :boolean(1)
#  creator_shipper_facility_id          :integer(4)
#  service_name                         :string(20)
#  provided_service_option_id           :integer(4)
#  invoice_number                       :string(30)
#  type                                 :string(20)
#  fleet_owner                          :string(50)
#  fleet_owner_contact                  :string(100)
#  number_of_stops                      :integer(4)
#  number_of_packages                   :integer(4)
#  dispatch_date                        :datetime
#  due_date                             :datetime
#  reason_for_canceling                 :integer(4)
#  reason_for_canceling_additional_text :string(255)
#  ready_for_pickup_at                  :datetime
#  eta                                  :datetime
#  service_id                           :integer(4)
#  consignment_value                    :string(10)
#  rating_rule_id                       :integer(4)
#  contract_id                          :integer(4)
#  is_rate_copied_from_response         :boolean(1)
#  invoice_id                           :integer(4)
#  lane_id                              :integer(4)
#  current_location_facility_id         :integer(4)
#  volume                               :float
#  weight_per_cft                       :float
#

