class Uiapi::FacilitiesController < Uiapi::UiapisController
  before_action :get_facility, only: [:show]
  before_action :management_or_manage_permission

  def show
    respond_to do |format|
      format.json {render json: @facility}
    end
  end

  def get_facility_list
    _facilities = []
    if params[:customer_id].present?
      _facilities = @current_company.customer_facilities.where("company_relationships.customer_id in (select customer_id from company_relationships where vendor_id = ?)", params[:customer_id])
      if params[:sec_cust_id].present?
        _facilities = _facilities.where("companies.id = ?", params[:sec_cust_id])
      elsif params[:sec_cust_text].present?
        _facilities = _facilities.where("companies.name like ? OR companies.code like ?", "%#{params[:sec_cust_text]}%", "%#{params[:sec_cust_text]}%")
      end
      if params[:sec_facility_id].present?
        _facilities = _facilities.where("facilities.id = ?", params[:sec_facility_id])
      elsif params[:sec_facility_text].present?
        _facilities = _facilities.where("facilities.name like ? OR facilities.code like ?", "%#{params[:sec_facility_text]}%", "%#{params[:sec_facility_text]}%")
      end
      _facilities  = _facilities.where(city: params[:city]) if params[:city].present?
      _facilities  = _facilities.where(state: params[:state]) if params[:state].present?
      _facilities  = _facilities.where(pin: params[:pincode]) if params[:pincode].present?
    end

    @data_list = []
    _facilities.preload(:company).each do |f|
      data = {}
      data[:id]             = f.id
      data[:company_name]   = f.company_name
      data[:company_code]   = f.company.code.present? ? "(#{f.company.code})" : ""
      data[:company_active] = f.company.state == "suspended"
      data[:name]           = f.name
      data[:code]           = f.code
      data[:pincode]        = f.pin
      data[:address]        = f.address_lines
      data[:city]           = f.city
      data[:state]          = f.state
      @data_list << data
    end

    respond_to do |format|
      format.json {render json: {facility_list: @data_list}, status: 200 }
    end
  end

  def get_facility_json
    @facility = Facility.find_by_id(params[:id])
    respond_to do |format|
      if @facility.present?
        format.json {render json: {facility: @facility.dashboard_data, company_name: @facility.company_name} }
      else
        format.json {render json: {exception: @facility.errors.full_messages }, status: :unprocessable_entity }
      end
    end
  end

  def update_facility
    facility_methods = [:name, :code, :address_line1, :address_line2, :address_line3, :city, :state, :pin, :tin, :gst_no,
                        :facility_ref1, :facility_ref2, :facility_ref3, :attr_lat, :attr_lng]
    @facility = Facility.find_by_id(params[:id])
    respond_to do |format|
      if @facility.present? && @facility.update_attributes(params[:facility].select{|k,v| k.to_sym.in?(facility_methods)})
        format.json {render json: {facility: @facility.dashboard_data, company_name: @facility.company_name} }
      else
        format.json {render json: {exception:  @facility.errors.full_messages }, status: :unprocessable_entity }
      end
    end
  end

  private

  def get_facility
    # find will throw exception. Intetionally
    @facility = current_user.employed_by.facilities.find(params[:id])
  end
end

