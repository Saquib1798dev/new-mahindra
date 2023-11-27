class Admin::HoldTypesController < DesktopController
  before_filter :management_login_required
  before_filter :set_menu_to_settings
  before_filter :set_second_level_menu_to_hold_types
  # GET /admin/hold_types
  # GET /admin/hold_types.json
  def index
    if params[:search]
      @admin_hold_types = HoldType.search(params[:search]).order('created_at DESC').paginate :page => params[:page], :per_page => 15
    else
      @admin_hold_types = HoldType.order('created_at DESC').paginate :page => params[:page], :per_page => 15
    end

    respond_to do |format|
      format.html # index.html.erb
      format.json { render json: @admin_hold_types }
    end
  end

  # GET /admin/hold_types/1
  # GET /admin/hold_types/1.json
  def show
    @admin_hold_type = HoldType.find(params[:id])

    respond_to do |format|
      format.html # show.html.erb
      format.json { render json: @admin_hold_type }
    end
  end

  # GET /admin/hold_types/new
  # GET /admin/hold_types/new.json
  def new
    @admin_hold_type = HoldType.new

    respond_to do |format|
      format.html # new.html.erb
      format.json { render json: @admin_hold_type }
    end
  end

  # GET /admin/hold_types/1/edit
  def edit
    @admin_hold_type = HoldType.find(params[:id])
  end

  # POST /admin/hold_types
  # POST /admin/hold_types.json
  def create
    @admin_hold_type = HoldType.new(params[:hold_type])

    respond_to do |format|
      if @admin_hold_type.save
        format.html { redirect_to admin_hold_types_path, notice: 'Hold type was successfully created.' }
        format.json { render json: @admin_hold_type, status: :created, location: admin_hold_types_path }
      else
        format.html { render action: "new" }
        format.json { render json: @admin_hold_type.errors, status: :unprocessable_entity }
      end
    end
  end

  # PUT /admin/hold_types/1
  # PUT /admin/hold_types/1.json
  def update
    @admin_hold_type = HoldType.find(params[:id])

    respond_to do |format|
      if @admin_hold_type.update_attributes(params[:hold_type])
        format.html { redirect_to admin_hold_types_path, notice: 'Hold type was successfully updated.' }
        format.json { head :ok }
      else
        format.html { render action: "edit" }
        format.json { render json: @admin_hold_type.errors, status: :unprocessable_entity }
      end
    end
  end

  # DELETE /admin/hold_types/1
  # DELETE /admin/hold_types/1.json
  def destroy
    @admin_hold_type = HoldType.find(params[:id])
    @admin_hold_type.destroy

    respond_to do |format|
      format.html { redirect_to admin_hold_types_url }
      format.json { head :ok }
    end
  end


  def settings
  end

  def get_prohibit_actions
    @hold_type = HoldType.find(params[:hold_type_id])
    @subscribed_hold_type_privileges = @hold_type.build_subscribed_hold_type_privileges
  end

  def update_prohibit_actions
    @hold_type = HoldType.find(params[:hold_type_id])
    if @hold_type.update_privileges(params[:hold_type])
      flash[:notice] = "Successfully updated information."
      redirect_to admin_hold_types_url
    else
      render :action => 'get_prohibit_actions'
    end
  end

  private

  def set_second_level_menu_to_hold_types
    @show_second_level_menu = true
    @selected_nav_link = 'admin/hold_types'
  end
end
