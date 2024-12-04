class TagsController < DesktopController
   before_action :only => [ :index, :update, :create, :edit, :new] {|c| c.authorize_filter(:manage_tags) }
   before_action :has_permission,  :only => [:edit, :create, :update, :destroy]

  def index
    @tags = current_company.owned_tags
    respond_to do |format|
      format.html # index.html.erb
    end
  end

  def new
    @tag = Tag.new
    respond_to do |format|
      format.html # new.html.erb
    end
  end

  def create
    respond_to do |format|
      if @tag.save
        format.html { redirect_to tags_path, notice: 'Tag was successfully created.' }
      else
        format.html { render action: "new" }
      end
    end
  end

  def edit
  end

  def update
    respond_to do |format|
      if @tag.update_attributes(params[:tag])
        format.html { redirect_to tags_path, notice: 'Tag was successfully updated.' }
      else
        format.html { render action: "edit" }
      end
    end
  end

  def destroy
    @tag.destroy
    respond_to do |format|
      format.html { redirect_to tags_url, notice: 'Tag was successfully deleted.' }
    end

  end



   private

   def has_permission
    if params[:id].present?
      @tag = Tag.find(params[:id])
    elsif params[:tag].present?
      @tag = Tag.new(params[:tag])
      @tag.shipx_customer_id = current_company_id
    else
      logger.info("Didn't find id or additional_ref_config in parameters.")
      return false
    end

   end




end
