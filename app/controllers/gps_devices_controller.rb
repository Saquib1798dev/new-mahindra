# == Schema Information
#
# Table name: gps_devices
#
#  id                  :integer          not null, primary key
#  service_provider_id :integer
#  identifier          :string(256)
#  creator_id          :integer
#  updater_id          :integer
#  created_at          :datetime
#  updated_at          :datetime
#  phone_number        :string(20)
#  data_provider       :string(64)
#  reference_number    :string(255)
#

class GpsDevicesController < DesktopController
  before_action :management_login_required
  before_action :get_service_provider_or_partner
  before_action :set_second_level_menu_to_corporate_or_vendor

  def create
    @gps=GpsDevice.new(:identifier => params[:gps_device]['identifier'],:phone_number => params[:gps_device]['phone_number'],:data_provider => params[:gps_device]['data_provider'] ,:service_provider_id => @service_provider.id,:reference_number => params[:gps_device]['reference_number'],:sim_based => params[:gps_device]['sim_based'])
    if @gps.save
       flash[:notice] = "Successfully created GPS device."
       redirect_to service_provider_gps_devices_path(@service_provider)
    else 
      flash[:error] = "Identifier needs to be unique"
      render action: 'new'
    end
  end

  def edit
    @gps = @service_provider.gps_devices.find(params[:id])
    render_facebox_block
  end

  def update
    @gps = @service_provider.gps_devices.find(params[:id])
    if @gps.update_attributes(:identifier => params[:gps_device]['identifier'],:phone_number => params[:gps_device]['phone_number'],:data_provider => params[:gps_device]['data_provider'] ,:service_provider_id => @service_provider.id, :sim_based => params[:gps_device]['sim_based'])
       flash[:notice] = "Successfully updates GPS device."
       redirect_to service_provider_gps_devices_path(@service_provider)
    else 
      flash[:error] = "Identifier needs to be unique."
      render action: 'edit'
    end
  end

  def new
    #@service_provider=GpsDevice.find_by_service_provider_id(params[:service_provider_id])
    @gps=@service_provider.gps_devices.new
    render_facebox_block
  end

  def destroy
    @gps=GpsDevice.find_by_id(params[:id])
     if @gps.destroy
      flash[:notice] = "Successfully Deleted."
      redirect_to service_provider_gps_devices_path(@service_provider)
    else
      flash[:error] = "Problem in Deletion."
    end    
  end

  def index
    @gps_devices = GpsDevice.where(service_provider_id: @service_provider.try(:id))
  end

  private
    def get_service_provider_or_partner
    if params[:service_provider_id] != current_company.id.to_s
      @service_provider = current_company.vendors.find_by_id(params[:service_provider_id])
      if @service_provider.blank?
        flash[:notice] = 'Sorry, this is not a valid url.'
        redirect_to_referer_or_default(partners_path(:partner => VENDOR))
      else
        @partner = @service_provider
        @vendor = true
      end
    else
      get_service_provider
      @vendor = false
    end
  end

  def get_service_provider
    @service_provider = current_user.employed_by
  end

  def set_second_level_menu_to_corporate_or_vendor
    @show_second_level_menu = true
    @selected_nav_link = (@vendor == true ? "vendors" : "service_provider")
  end

end
