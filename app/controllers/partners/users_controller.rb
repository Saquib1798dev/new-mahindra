class Partners::UsersController < Partners::RelationshipsController
  before_action :management_login_required
  before_action :set_partner, :set_facility
  before_action :set_user, :only => [:show, :edit, :update, :destroy]

  #filter_access_to :all, :model => 'User'

  def index
    redirect_to partner_facility_path(@partner, @facility, :partner => @partner_type)
  end

  def show
    redirect_to :action => "edit", :partner => @partner_type
  end

  def edit
    set_vars_for_subscription
  end

  def update
    currently_subscribed_facility_ids = @user.facility_users.map {|fu| fu.facility_id }
    final_subscribed_facility_ids = params[:subscribed_facility_ids].present? ? params[:subscribed_facility_ids].keys.map {|fids| fids.to_i} : []

    removed_subscribed_facility_ids = currently_subscribed_facility_ids.select { |id| final_subscribed_facility_ids.exclude?(id) }
    removed_subscriptions = @user.facility_users.select do |fu|
      removed_subscribed_facility_ids.include?(fu.facility_id)
    end
    removed_subscriptions.each do |removed|
      if removed.destroy then
        @user.facility_users.delete(removed)
        #User save tries
        #to add to subscription to primary facility it is not there.
        #here we must remove ony when destroy was successful.
      end
    end

    new_subscribed_facility_ids = final_subscribed_facility_ids.reject{ |id| currently_subscribed_facility_ids.include?(id) }
    new_subscribed_facility_ids.each do |id|
      fu = @user.facility_users.build
      fu.facility_id = id
    end
    if params[:user][:mobile_number].blank? || TranstechHelper.valid_for_country?(params[:user][:mobile_number],params[:user][:country_code])
      if @user.update_attributes(params[:user])
        flash[:notice] = "User updated"
        redirect_to :action=>"edit", :partner => @partner_type
      else
        set_vars_for_subscription
        render :action=>"edit", :partner => @partner_type
      end
    else
      flash[:error] = "Please enter the valid Phone number"
      redirect_to :action=>"edit", :partner => @partner_type
    end
  end

  def new
    @user = @facility.owned_users.build(:company_id => @partner.id)
  end

  def create
    @user = @facility.owned_users.new params[:user]
    logger.info "#{@user.facility_id}:#{@facility.id}"
    raise Exception.new("User not attached to facility") unless @user.facility_id == @facility.id
    if @user.save
      redirect_to partner_facility_path(@partner, @facility, :partner => @partner_type)
    else
      render :action=>"new", :partner => @partner_type
    end
  end

  def destroy
    #If user was created by my company and it is not my primary user, then I can delete it.
    # if (User.find(@user.creator_id).employed_by.id == current_user.employed_by.id) then
    # if @user.creator.blank? || @user.creator.employed_by == current_company 
    if true
      begin
        @user.destroy
      rescue ShipxException =>e
        flash[:error] = e.message
      end
    end
    redirect_to partner_facility_path(@partner, @facility, :partner => @partner_type)
  end

  protected

  def set_user
    #@user = @facility.owned_users.find(params[:id]) unless params[:id].blank?
    #@user = @facility.users.find(params[:id]) unless params[:id].blank?
    @user = @partner.users.find(params[:id]) unless params[:id].blank?
  end

  def set_vars_for_subscription
    @subscribed_facilities = @user.facilities
    @subscribable_facilities = @partner.facilities.reject do |f|
      subscribed_f = @user.facilities.select { |sf| sf.id == f.id }
      subscribed_f.size > 0
    end
    @unalterable_subscriptions = @user.facility_users.select { |fu| !fu.allow_delete?}
  end

end
