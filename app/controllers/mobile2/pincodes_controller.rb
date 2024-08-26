class Mobile2::PincodesController < Mobile2::Mobile2Controller
  layout 'mobile2'
  before_action :get_region_details, only: [:pincode_enquiry_form, :pincode_enquiry_details]
  before_action :only => [:pincode_enquiry_form, :pincode_enquiry_details]  {|c| c.authorize_filter([:pincode_enquiry])}

  def pincode_enquiry_form
  end

  def pincode_enquiry_details
    if @pin_code.present?
      redirect_to action: 'pincode_enquiry_form', pin_code: @pincode
    else
      flash[:warning] = "Invalid Pincode"
      render 'pincode_enquiry_form'
    end
  end

  private
  def get_region_details
    @pincode =  params[:pin_code].try(:strip)
    @pin_code, @pin_code_city, @pin_code_state = PinCode.pin_with_city_state(@pincode)
    region_details = RegionDetail.where(pincode: @pin_code.code).eager_load(:region).where(regions: {company_id: current_company_id, region_type: 'pincode'}).all if @pin_code.present?
    @region_names = region_details.map(&:region).map(&:name).join(',') if region_details.present?
  end
end
