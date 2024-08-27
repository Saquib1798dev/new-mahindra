# == Schema Information
#
# Table name: phone_geolocations
#
#  id                          :integer          not null, primary key
#  phone_number                :string(20)
#  logged_at                   :datetime
#  lat                         :decimal(10, 7)
#  lng                         :decimal(10, 7)
#  created_at                  :datetime
#  updated_at                  :datetime
#  gps_device_id               :integer
#  event_type                  :string(50)
#  event_location              :string(256)
#  gps_device_identifier       :string(256)
#  shipment_identifier         :string(256)
#  eventable_type              :string(64)
#  eventable_id                :integer
#  vehicle_number              :string(16)
#  vehicle_service_provider_id :integer
#  event_location_facility_id  :integer
#  event_recorded              :boolean          default(FALSE)
#  temperature                 :float
#  reported_by                 :string(255)
#  recorded_by                 :string(255)
#

class PhoneGeolocationsController < DesktopController
  before_filter :login_required
  before_filter :set_menu_to_bookings
  before_filter :get_phone_number
	def show_phone
    geolocations = PhoneGeolocation.where(:phone_number => @phone_number).order('id desc').limit(5)
    geolocations = geolocations.sort_by(&:id) # to show blue markers on the top.
    show_geotrack(geolocations) if geolocations
	end
  
  def get_phone_number
    @document = current_company.challans.find_by_id(params[:challan_id]) || current_company.outgoing_lrs.find_by_id(params[:challan_id])
    @document = current_company.incoming_challans.find_by_id(params[:challan_id]) || current_company.lrs.find_by_id(params[:challan_id]) if @document.blank?
    if @document.blank? 
      render "#{Rails.root.to_s}/public/404.html"
    end
    
    @phone_number = @document.driver1_mobile_number
  end
end

