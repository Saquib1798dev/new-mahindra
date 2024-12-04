# == Schema Information
#
# Table name: drivers
#
#  id                       :integer          not null, primary key
#  name                     :string(100)
#  mobile_number            :string(20)
#  license                  :string(255)
#  licensecopy_file_name    :string(255)
#  licensecopy_content_type :string(255)
#  licensecopy_file_size    :integer
#  created_at               :datetime
#  updated_at               :datetime
#  company_id               :integer
#  pan_number               :string(255)
#  aadhar_number            :string(255)
#  bank_name                :string(255)
#  account_number           :string(255)
#  bank_branch              :string(255)
#  licence_expiring_at      :date
#
# Indexes
#
#  index_drivers_on_id    (id)
#  index_drivers_on_name  (name)
#

class DriversController < DesktopController
  before_action :service_provider_login_required,  :except => [:ajax_new, :ajax_create]
  before_action :management_login_required,   :only   => [:index, :destroy]
  before_action :only => [:new, :create, :show, :ajax_new, :ajax_create, :edit, :update] {|c| c.authorize_filter(:manage_drivers) }
  before_action :get_driver,                  :except => [:index, :new, :create]
  # GET /drivers
  # GET /drivers.json
  def index
    @drivers =  Driver.paginate(page: params[:page], per_page: 30)
  end

  # GET /drivers/1
  # GET /drivers/1.json
  def show
    unless @driver
      flash[:notice] = "sorry no driver details found"
      redirect_to subscribed_drivers_path
    end
  end

  def new
    @driver = Driver.new(mobile_number: params[:mobile_number])
    render_facebox_block
  end

  def create
    @driver = Driver.new(params[:driver])
    if @driver.save && @driver.subscribed_drivers.create(company_id: current_company.try(:id))
      flash[:success] = 'Driver record created'
      redirect_to subscribed_drivers_path
    else
      render action: 'new'
    end
  end

  def ajax_new
    mobile_number = TranstechHelper.normalize_phone(params[:mobile_number], false, params[:country_code])
    if params[:vehicle_edit].present?
      @driver = Driver.find_by_mobile_number(mobile_number)
      @driver = Driver.new(mobile_number: mobile_number, country_code: params[:country_code]) if !@driver.present?
    else
      @driver = Driver.new(mobile_number: mobile_number, country_code: params[:country_code])
    end
    render_facebox_block
  end

  def ajax_create
    flag = true
    mobile_number = TranstechHelper.normalize_phone(params[:driver][:mobile_number],false,params[:driver][:country_code])
    if params[:driver_id].present?
      @driver = Driver.find_by_id(params[:driver_id])
      if @driver.mobile_number == mobile_number
        if @driver.name.downcase != params[:driver][:name].downcase
          @driver.errors[:base] << "The number is already associated with driver #{@driver.name}. Do you want to continue ?"
          flag = false
        else
          flag = @driver.present? && @driver.update_attributes(params[:driver])
        end
      else
        @driver = Driver.new(params[:driver])
        flag =  @driver.save && @driver.subscribed_drivers.create(company_id: current_company.try(:id))
      end
    else
      @driver = Driver.where("company_id is null").where(mobile_number: mobile_number).last if mobile_number.present?
      if @driver.present?
        if @driver.name.downcase != params[:driver][:name].downcase
          @driver.errors[:base] << "The number is already associated with driver #{@driver.name}. Do you want to continue ?"
          flag = false
        end
      else
        @driver = Driver.new(params[:driver])
        flag =  @driver.save && @driver.subscribed_drivers.create(company_id: current_company.try(:id))
      end
    end
    respond_to do |format|
      if flag.present?
        format.js
      else
        format.js { render_to_facebox :template => "/drivers/ajax_new", :msg => @driver.errors.full_messages.safe_join_for_html('<br/>') }
      end
    end
  end

  # GET /drivers/1/edit
  def edit
    render_facebox_block
  end

  # PUT /drivers/1
  # PUT /drivers/1.json
  def update
    @driver.assign_attributes(params[:driver])
    if @driver.valid?
      if (current_company.sms_notifier_class.blank? || Otp.verify_otp_input(@driver.try(:mobile_number), @driver, params[:otp]).present?) && @driver.save
        flash[:success] = 'Driver record updated'
        redirect_to driver_path(@driver)
      else
        flash[:error] = 'Enter Valid OTP'
        render :action => "edit"
      end
    else
      render :action => "edit"
    end
  end

  # DELETE /drivers/1
  # DELETE /drivers/1.json
  def destroy
    if @driver.present? && @driver.destroy
      flash[:notice] = "Driver record deleted"
    else
      flash[:notice] = "Driver could not be deleted"
    end
    redirect_to(drivers_path)
  end

  def generate_otp
    mobile_number = TranstechHelper.normalize_phone(params[:mobile_number], false)
    Otp.manage_otp(@driver, mobile_number, self.request.remote_ip, 'driver_approval_otp_template') if mobile_number.is_numeric?
    render :nothing => true
  end

  protected
    def get_driver
      @driver = Driver.find_by_id(params[:id])
    end
end
