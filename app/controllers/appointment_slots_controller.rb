# == Schema Information
#
# Table name: appointment_slots
#
#  id         :integer          not null, primary key
#  company_id :integer
#  name       :string(255)
#  slot_from  :string(5)        default("09:00")
#  slot_to    :string(5)        default("18:00")
#  cut_off    :float
#  creator_id :integer
#  updater_id :integer
#  created_at :datetime         not null
#  updated_at :datetime         not null
#

class AppointmentSlotsController < DesktopController
  before_action :management_or_manage_permission
  before_action :get_shipper_or_partner
  before_action :set_second_level_menu_to_customers

  def index
    @company = @shipper.present? ? @shipper : @service_provider
    @appointment_slots = @company.appointment_slots.paginate :page => params[:page], :per_page => 30
  end
  
  def new
    @company = @shipper.present? ? @shipper : @service_provider
    @appointment_slot = @company.appointment_slots.build
    respond_to do |format|
      format.html
      format.js { render_to_facebox }
    end
  end
  
  def create
    @company = @shipper.present? ? @shipper : @service_provider
    @appointment_slot = @company.appointment_slots.build(params[:appointment_slot])
    if @appointment_slot.save
      flash[:notice] = "Successfully created Appointment Slot."
      if @shipper.present?
         redirect_to shipper_appointment_slots_path(:shipper_id => @company.id)
      else
        redirect_to service_provider_appointment_slots_path(:service_provider_id => @company.id)
      end
    else
      render :action => 'new'
    end
  end

  def show
    @company = @shipper.present? ? @shipper : @service_provider
    @appointment_slot = @company.appointment_slots.find_by_id(params[:id])
  end

  def edit
    @company = @shipper.present? ? @shipper : @service_provider
    @appointment_slot = @company.appointment_slots.find_by_id(params[:id])
    respond_to do |format|
      format.html
      format.js { render_to_facebox }
    end
  end

  def update
    @company = @shipper.present? ? @shipper : @service_provider
    @appointment_slot = @company.appointment_slots.find_by_id(params[:id])
    if @appointment_slot.update_attributes(params[:appointment_slot])
      flash[:notice] = "Successfully updated Appointment Slot."
      if @shipper.present?
        redirect_to shipper_appointment_slots_path(:shipper_id => @company.id)
      else
        redirect_to service_provider_appointment_slots_path(:service_provider_id => @company.id)
      end
    else
      render :action => 'edit'
    end
  end
  
  def destroy
    @company = @shipper.present? ? @shipper : @service_provider
    @appointment_slot = @company.appointment_slots.find_by_id(params[:id])
    if @appointment_slot.destroy
      flash[:notice] = "Successfully deleted Appointment Slot."
      if @shipper.present?
         redirect_to shipper_appointment_slots_path(:shipper_id => @company.id)
      else
        redirect_to service_provider_appointment_slots_path(:service_provider_id => @company.id)
      end
    else
      flash[:error] = @appointment_slot.errors.full_messages.join("\n")
      if @shipper.present?
         redirect_to shipper_appointment_slots_path(:shipper_id => @company.id)
      else
         redirect_to service_provider_appointment_slots_path(:service_provider_id => @company.id)
      end
    end
  end

  private

  def set_second_level_menu_to_customers
    @show_second_level_menu = true
    @selected_nav_link = (@customer == true ? "customers" : "appointments")
  end

  def get_shipper
    @shipper = current_user.employed_by if shipper?
    if @shipper.blank?
      flash[:notice] = 'Sorry, this is not a valid url.'
      redirect_to_referer_or_default('/')
    end
  end

  def get_shipper_or_partner
    @shipper = current_company.customers.find_by_id(params[:shipper_id]) if params[:shipper_id].present?
    @service_provider = current_company if params[:service_provider_id].present?
    
    if @shipper.present?
      @partner = @shipper
      @customer = true
    elsif @shipper.blank? && params[:shipper_id] != current_company.id.to_s && params[:service_provider_id].blank?
      flash[:notice] = 'Sorry, this is not a valid url.'
      redirect_to_referer_or_default(partners_path(:partner => CUSTOMER))
    elsif current_company.is_a?(ServiceProvider)
      @service_provider = current_company
    else
      get_shipper
      @customer = false
    end
    @is_primary_customer = current_company.primary_customers.where(id: @shipper.try(:id)).present?
  end
end
