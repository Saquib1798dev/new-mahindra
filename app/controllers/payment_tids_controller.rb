class PaymentTidsController < DesktopController
  before_filter :only => [:index, :new, :create, :edit, :update, :destroy, :activate, :deactivate, :default_config] {|c| c.authorize_filter([:manage_payment_accounts]) }

  def index
    @payment_tids = current_company.payment_tids
  end

  def destroy
    payment_tid = current_company.payment_tids.find_by_id(params[:id])
    if payment_tid.present? && payment_tid.destroy
      flash[:notice] = "Successfully destroyed Payment TID."
    else
      flash[:error] = payment_tid.errors.full_messages.to_sentence.presence || "Unable to delete the payment tid"
    end
      redirect_to payment_tids_path
  end

  def edit
    @payment_tid = current_company.payment_tids.find_by_id(params[:id])
    @payment_account = current_company&.active_payment_accounts&.map{|pa| ["#{current_company&.name} (#{pa.display_payment_account})", pa.id]}
    @config = @payment_tid&.editable_config
    render_facebox_block
  end

  def update
    @payment_tid = current_company.payment_tids.find_by_id(params[:id])
    @payment_tid.assign_attributes(params[:payment_tid])
    @payment_tid.config = process_config(@payment_tid.config, params[:config])
    if @payment_tid.save
      flash[:notice] = "Successfully updated Payment TID"
      redirect_to payment_tids_path
    else
      flash[:error] = "Unable to update the Payment TID"
      render :edit
    end
  end

  def deactivate
    @payment_tid = current_company.payment_tids.find_by_id(params[:id])
    @payment_tid.is_active = false
    if @payment_tid.save
      flash[:success] = 'Payment TID was successfully deactivated.'
    else
      flash[:error] = @payment_tid.errors.full_messages.join(", ").presence || "Error deactivating Payment TID"
    end
    redirect_to payment_tids_path
  end

  def activate
    @payment_tid = current_company.payment_tids.find_by_id(params[:id])
    @payment_tid.is_active = true
    if @payment_tid.save
      flash[:success] = 'Payment Account was successfully activated.'
    else
      flash[:error] = @payment_tid.errors.full_messages.join(", ").presence || 'Error activating Payment TID'
    end
    redirect_to payment_tids_path
  end

  def new
    @payment_tid = current_company.payment_tids.new
    render_facebox_block
  end

  def create
    @payment_tid = current_company.payment_tids.new(params[:payment_tid])
    default_config = PaymentTid.default_config_for(@payment_tid.impl_class)
    @payment_tid.config = process_config(default_config, params[:config])
    @payment_tid.is_active = true
    if @payment_tid.save
      flash[:success] = "Successfully created Payment TID"
      redirect_to payment_tids_path
    else
      flash[:error] = @payment_tid.errors.full_messages.to_sentence
      render :action => 'new'
    end
  end

  def default_config
    @config = PaymentTid.default_config_for(params[:impl_class])
    respond_to do |format|
      format.js
    end
  end

  private
  def process_config(current_config, config_params)
    params_attrs = config_params[:config_attrs] if config_params.is_a?(Hash)
    return current_config if params_attrs.blank?
    config_attrs = Hash.new
    params_attrs.each do |data|
      key = current_config.keys.detect { |k| k.to_s == data[:config_name].to_s }
      next unless key.present?
      config_attrs[key] = data[:config_value]
    end
    current_config.merge(config_attrs)
  end

end
