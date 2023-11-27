class TagRelationshipsController < DesktopController
  
  before_filter :get_taggable, only: [:tag, :untag]

  def tag
    unless params[:tag].present?
      flash[:error] = "Please select a tag"
      redirect_to_referer_or_default(dashboard_url)
      return
    end
    if @taggable.tag_with_str(params[:tag], :tags, @shipx_customer) 
      flash[:success]= "Successfully Updated Tag"
      redirect_to_referer_or_default(dashboard_url)
    else
      flash[:error] = @taggable.full_messages.join("\n")
      redirect_to_referer_or_default(dashboard_url)
    end

  end

  def untag
    if @taggable.untag_str(params[:tag], :tags, @shipx_customer)
      flash[:success] = "Successfully Removed Tag"
      redirect_to_referer_or_default(dashboard_url)
    else
      flash[:error] = @taggable.full_messages.join("\n")
      redirect_to_referer_or_default(dashboard_url)
    end


  end

  private

  def get_taggable
    @taggable_id = params[:taggable_id]
    @taggable_type = params[:taggable_type]
    @taggable = @taggable_type&.constantize&.find(@taggable_id)

    #Need to change this later.
    get_shipx_customer
    _is_current_user_has_access =  @shipx_customer.id == current_user.company_id

    if !@taggable.present? || !_is_current_user_has_access || !@taggable.user_has_manage_tag_privilege?(current_user)
      flash[:error] = 'Not Authorized'
      redirect_to_referer_or_default(dashboard_url)
    end

  end

  def get_shipx_customer
    @shipx_customer ||= @taggable.respond_to?(:shipx_customers) && @taggable.shipx_customers.include?(current_company) ? current_company : @taggable&.shipx_customer
  end


end
