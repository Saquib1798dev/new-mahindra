class Partners::SubscribedUsersController < Partners::RelationshipsController
  before_action :management_login_required
  before_action :set_partner, :set_facility

  #filter_access_to :all, :model => 'Facility'

  def new
    set_vars
    respond_to do |format|
      format.html
      format.js {render_to_facebox}
    end
  end

  def create
    currently_subscribed_user_ids = @facility.facility_users.map {|fu| fu.user_id }
    final_subscribed_user_ids = params[:subscribed_user_ids].present? ? params[:subscribed_user_ids].keys.map {|uids| uids.to_i} : []

    removed_subscribed_user_ids = currently_subscribed_user_ids.select { |uid| final_subscribed_user_ids.exclude?(uid) }
    removed_subscriptions = @facility.facility_users.select do |fu|
      removed_subscribed_user_ids.include?(fu.user_id)
    end
    removed_subscriptions.each do |removed|
      if removed.destroy then
        @facility.facility_users.delete(removed)
        #Facility save tries
        #to add to subscription to primary user it is not there.
        #here we must remove ony when destroy was successful.
      end
    end

    new_subscribed_user_ids = final_subscribed_user_ids.reject{ |uid| currently_subscribed_user_ids.include?(uid) }
    new_subscribed_user_ids.each do |uid|
      fu = @facility.facility_users.build
      fu.user_id = uid.to_i
    end
    @facility.save
    redirect_to partner_facility_path(@partner, @facility, :partner => @partner_type)
  end

  protected
  def set_vars
    @subscribed_users = @facility.users
    @subscribable_users = @partner.users.reject do |u|
      subscribed_u = @facility.users.select{ |fu| fu.id == u.id }
      subscribed_u.size > 0
    end
    @unalterable_subscriptions = @facility.facility_users.select { |fu| !fu.allow_delete?}
  end

end
