class Admin::PinCodesController < DesktopController
  before_action :admin_login_required
  before_action :set_menu_to_settings
  before_action :set_second_level_menu_to_pin_codes

  def index
    @pin_codes = PinCode.order(:code).paginate :per_page => 100, :page => params[:page]
  end

  def search
    if params[:q].present?
      pin_codes = PinCode.where("code LIKE ?", "#{params[:q]}%").limit(DEFAULT_SEARCH_PAGE_SIZE)
    end
    @pin_codes = (pin_codes.present? ? pin_codes.flatten.compact : []).paginate :per_page => DEFAULT_SEARCH_PAGE_SIZE
    render :action => 'index'
  end

  #---Commenting out since we are not doing a Xapian search for Pin---
  
  # def search
  #   @search_result = true
  #   @display_query = params[:q]
  #   @referer = params[:referer]
  #   if params[:q].present?
  #     search = ActsAsXapian::Search.new([PinCode], params[:q], :limit => DEFAULT_SEARCH_PAGE_SIZE)
  #     pin_codes = search.results.collect { |result| result[:model] }
  #   end
  #   @pin_codes = (pin_codes.present? ? pin_codes : []).paginate :per_page => DEFAULT_SEARCH_PAGE_SIZE
  #   render :action => 'index'
  # end

  #---End---

  def home
  end

  def show
    @pin_code = PinCode.find(params[:id])
  end

  def new
    @pin_code = PinCode.new
  end

  def create
    @pin_code = PinCode.new(params[:pin_code])
    if @pin_code.save
      flash[:notice] = "Successfully created pin code."
      redirect_to admin_pin_code_path(@pin_code)
    else
      render :action => 'new'
    end
  end

  def edit
    @pin_code = PinCode.find(params[:id])
  end

  def update
    @pin_code = PinCode.find(params[:id])
    if @pin_code.update_attributes(params[:pin_code])
      flash[:notice] = "Successfully updated pin code."
      redirect_to admin_pin_code_path(@pin_code)
    else
      render :action => 'edit'
    end
  end
  
  def destroy
    @pin_code = PinCode.find(params[:id])
    @pin_code.destroy
    flash[:notice] = "Successfully destroyed pin code."
    redirect_to admin_pin_codes_url
  end

  private
  
  def set_second_level_menu_to_pin_codes
    @show_second_level_menu = true
    @selected_nav_link = 'admin/pin_codes'
  end
end
