class PaymentTidRelationshipsController < ApplicationController
    before_action :get_facility
    before_action :only => [:index, :new, :create, :destroy] {|c| c.authorize_filter([:manage_payment_accounts]) }
  
  def index
    @payment_tid_relationships = @facility.payment_tid_relationships.preload(:payment_tid).paginate(page: params[:page])
  end

  def destroy
    payment_tid_relationship = @facility.payment_tid_relationships.find_by_id(params[:id])

    if payment_tid_relationship.present? && payment_tid_relationship.destroy
      flash[:notice] = "Successfully destroyed Payment TID."
    else
      flash[:error] = "Unable to delete the payment tid association"
    end
      redirect_to payment_tid_relationships_path(:facility_id => @facility.id)
  end
  
  def create
    @payment_tid_relationship = @facility.payment_tid_relationships.new(params[:payment_tid_facility_relationship])
    if @payment_tid_relationship.save
      flash[:notice] = "Added payment tid to facility."
      redirect_to payment_tid_relationships_path(:facility_id => @facility.id)
    else
      render :action => 'new', facility_id: @facility.id
    end
  end

  def new
    @payment_tid_relationship = @facility.payment_tid_relationships.build
  end

  private

  def get_facility
    @facility = current_company.facilities.find_by_id(params[:facility_id]) if params[:facility_id].present?
    if @facility.blank?
      flash[:notice] = 'Sorry, this is not a valid url.'
      redirect_to_referer_or_default(dashboard_path)
    end
  end
end
