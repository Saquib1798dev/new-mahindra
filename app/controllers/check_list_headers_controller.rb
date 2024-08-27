# == Schema Information
#
# Table name: check_list_headers
#
#  id         :integer          not null, primary key
#  name       :string(255)
#  cl_type    :string(255)
#  start_date :date
#  end_date   :date
#  creator_id :integer
#  updater_id :integer
#  created_at :datetime         not null
#  updated_at :datetime         not null
#  status     :string(255)      default("Active")
#

class CheckListHeadersController < DesktopController 
  before_filter :set_second_level_menu_to_cl_headers
  before_filter :only => [:populate_header_detail, :create_data_entry] {|c| c.authorize_filter(:inspect_vehicle_on_handheld)}

  # GET /check_list_headers
  # GET /check_list_headers.json
  def index
    if params[:search] && current_user.is_tt?
       @check_list_headers = CheckListHeader.search(params[:search]).order('created_at DESC').paginate :page => params[:page], :per_page => 15
    elsif params[:search] && !current_user.is_tt?
      @check_list_headers = CheckListHeader.search(params[:search]).where(company_id: [current_company, nil].uniq).order('created_at DESC').paginate :page => params[:page], :per_page => 15
    elsif current_user.is_tt?
      @check_list_headers = CheckListHeader.order('created_at DESC').paginate :page => params[:page], :per_page => 15
    else
      @check_list_headers = CheckListHeader.where(company_id: [current_company, nil].uniq).order('created_at DESC').paginate :page => params[:page], :per_page => 15
    end

    respond_to do |format|
      format.html # index.html.erb
      format.json { render json: @check_list_headers }
    end
  end

  # GET /check_list_headers/1
  # GET /check_list_headers/1.json
  def show
    @check_list_header = CheckListHeader.find(params[:id])

    respond_to do |format|
      format.html # show.html.erb
      format.json { render json: @check_list_header }
    end
  end

  # GET /check_list_headers/new
  # GET /check_list_headers/new.json
  def new
    @check_list_header = CheckListHeader.new

    respond_to do |format|
      format.html # new.html.erb
      format.json { render json: @check_list_header }
    end
  end

  # GET /check_list_headers/1/edit
  def edit
    @check_list_header = CheckListHeader.find(params[:id])
  end

  # POST /check_list_headers
  # POST /check_list_headers.json
  def create
    @check_list_header = CheckListHeader.new(params[:check_list_header])
    respond_to do |format|
      if @check_list_header.save
        format.html { redirect_to check_list_headers_url, notice: 'Checklist created.' }
        format.json { render json: @check_list_header, status: :created, location: @check_list_header }
      else
        format.html { render action: "new" }
        format.json { render json: @check_list_header.errors, status: :unprocessable_entity }
      end
    end
  end

  # PUT /check_list_headers/1
  # PUT /check_list_headers/1.json
  def update
    @check_list_header = CheckListHeader.find(params[:id])

    respond_to do |format|
      if @check_list_header.update_attributes(params[:check_list_header])
        format.html { redirect_to check_list_headers_url, notice: 'Checklist updated.' }
        format.json { head :no_content }
      else
        format.html { render action: "edit" }
        format.json { render json: @check_list_header.errors, status: :unprocessable_entity }
      end
    end
  end

  # DELETE /check_list_headers/1
  # DELETE /check_list_headers/1.json
  def destroy
    @check_list_header = CheckListHeader.find(params[:id])
    if @check_list_header.facility_checklists.present? || @check_list_header.is_default?
        flash[:notice] = "Default checklist / Associated checklist cannot be deleted."
    else
    @check_list_header.destroy
    end
    respond_to do |format|
      format.html { redirect_to check_list_headers_url }
      format.json { head :no_content }
    end

  end

  #List for check list header detail depend on check list header
  def list_header_detail
    @cl_header = CheckListHeader.find(params[:id])
    @list_details = CheckListHeaderDetail.where(check_list_header_id:params[:id])
    return [] if @list_details.blank?
  end

  def get_header_detail
    @cl_header = CheckListHeader.find_by_id(params[:id])
    @list_detail = CheckListHeaderDetail.find_by_id(params[:check_list_header_detail_id])
    render_facebox_block
  end

  def update_header_detail
    @list_detail = CheckListHeaderDetail.find_by_id(params[:check_list_header_detail_id])
    begin
      @list_detail.update_attributes!(params[:check_list_header_detail])
      flash[:notice] = "CheckListHeaderDetail updated successfully."
    rescue Exception => e
      flash[:error] = "#{e.to_s}"
    end
    @cl_header = @list_detail&.check_list_header
    redirect_to list_header_detail_check_list_header_path(@cl_header)
  end

  #show check list header detail form to users
  def populate_header_detail
    @list_details = CheckListHeader.find(params[:id]).check_list_header_details.where(status:'Active')
    respond_to do |format|
      format.html
      format.js { render_to_facebox }
    end
  end

  #Creating or updating check list header detail
  def create_list_detail
    if params[:status] == "create"
      @list_detail = CheckListHeaderDetail.new(params[:detail])
      respond_to do |format|
          status = @list_detail.save  
          format.json { render json: (status ? @list_detail : @list_detail.errors)}
      end
    else
      @list_detail = CheckListHeaderDetail.find(params[:detail][:id])
      @list_detail.update_attribute(:status,params[:status])
      respond_to do |format|
          format.json { render json: {:status => params[:status]}}
      end
    end  
  end

  def create_data_entry
    if params[:data_entry].blank?
      flash[:error] = "Unable to create checklist"
    else
      begin
        if params["response_type"] == "Vehicle"
          @vehicle = Vehicle.find_by_id(params[:response_type_id])
          sv =  @vehicle.create_or_update_subscribed_vehicle!(current_user,params[:last_inspected_status])
          params[:response_type_id] = sv.id
          params[:response_type] = sv.class.name

        end
        CheckListResponseHeader.create_or_check_list_response(params)
        flash[:notice] = "Checklist created successfully."
      rescue Exception => e
        flash[:error] = "#{e.to_s}"
      end
    end
    redirect_depend_on_type
  end

  def show_header_detail
    @clrh = CheckListResponseHeader.fetch_active(params[:type],params[:id]).first
    @list_details = @clrh.check_list_response_details.where(status:true)
    @user = User.find(@list_details.first.creator_id)
    respond_to do |format|
      format.html
      format.js { render_to_facebox }
    end
  end

  private


  def set_second_level_menu_to_cl_headers
    @show_second_level_menu = true
    @selected_nav_link = 'check_list_headers'
  end

  def redirect_depend_on_type
    case params[:response_type]
    when "SubscribedVehicle"
      redirect_to vehicles_path
    when "Challan"
      redirect_to list_lr_detail_path(:id => params[:response_type_id])
    else
      redirect_to consignments_path
    end
  end

end
