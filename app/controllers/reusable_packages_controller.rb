class ReusablePackagesController < ApplicationController
  before_filter :only => [:index, :new, :create, :show, :edit, :update, :destroy] {|c| c.authorize_filter([:manage_reusable_packages])}
  before_filter :get_shipper
  before_filter :find_reusable_package, :only => [:show, :edit, :update, :destroy]

  def index
    if @partner.present?
      @reusable_labels = @partner.reusable_packages_as_shipper
    else
      @reusable_labels = current_company.reusable_packages_as_service_provider
    end
  end

  def new
    if @partner.present?
      @reusable_package = @partner.reusable_packages_as_shipper.new
    else
      @reusable_package = current_company.reusable_packages_as_service_provider.new
    end
  end

  def create
    if @partner.present?
      @reusable_package = @partner.reusable_packages_as_shipper.new(params[:reusable_package])
      if @reusable_package.save
        flash[:success] = "Successfully created"
        redirect_to reusable_packages_path(shipper_id: @partner.id)
      else
        flash[:error] = "#{@reusable_package.errors.full_messages.join(',')}"
        redirect_to :back
      end
    else
      @reusable_package = current_company.reusable_packages_as_service_provider.new(params[:reusable_package])
      if @reusable_package.save
        flash[:success] = "Successfully created"
        redirect_to reusable_packages_path
      else
        flash[:error] = "#{@reusable_package.errors.full_messages.join(',')}"
        redirect_to :back
      end
    end
  end

  def show
  end

  def edit
    
  end

  def update
    if @reusable_package.update_attributes(params[:reusable_package])
      flash[:success] = "Successfully updated"
      if @partner.present?
        redirect_to reusable_packages_path(shipper_id: @partner.id)
      else
        redirect_to reusable_packages_path
      end
    else
      flash[:error] = "#{@reusable_package.errors.full_messages.join(',')}"
      redirect_to :back
    end
  end

  def destroy
    if @reusable_package.destroy
      flash[:success] = "Successfully deleted"
      if @partner.present?
        redirect_to reusable_packages_path(shipper_id: @partner.id)
      else
        redirect_to reusable_packages_path
      end
    else
      flash[:error] = "#{@reusable_package.errors.full_messages.join(',')}"
      redirect_to :back
    end
  end

  private
  def find_reusable_package
    if @partner.present?
      @reusable_package = @partner.reusable_packages_as_shipper.where(id: params[:id]).first
    else
      @reusable_package = current_company.reusable_packages_as_service_provider.where(id: params[:id]).first
    end
  end

  def get_shipper
    if params[:shipper_id].presence || params[:reusable_package].try(:[],:company_role) == ReusablePackage::COMPANY_ROLE_SHIPPER
      @shipper_id = params[:shipper_id].presence || params[:reusable_package].try(:[],:company_id).presence
      @partner = Company.find(@shipper_id) if @shipper_id.present?
      @is_primary_customer = current_company.primary_customers.where(id: @partner.id).present? if @partner.present?
    end
    @company_name = @partner.present? ? @partner.name : current_company.name
  end
end
