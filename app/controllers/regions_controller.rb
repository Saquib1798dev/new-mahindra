# == Schema Information
#
# Table name: regions
#
#  id          :integer          not null, primary key
#  name        :string(255)
#  company_id  :integer
#  region_type :string(255)
#  state       :string(255)
#  creator_id  :integer
#  updater_id  :integer
#  created_at  :datetime         not null
#  updated_at  :datetime         not null
#

class RegionsController < DesktopController
	before_filter :login_required
	before_filter :get_service_provider

	def index
		if params[:q].present?
			@regions = @service_provider.regions.where("name like (?)","%#{params[:q]}%").order("name asc").paginate(:page => params[:page], :per_page =>30)
		else
			@regions = @service_provider.regions.order("name asc").paginate(:page => params[:page], :per_page =>30)
		end
	end

	def new
		@region = @service_provider.regions.build
		respond_to do |format|
	      format.html
	      format.js { render_to_facebox }
	    end
	end

	def create
		@region = @service_provider.regions.new(params[:region])
		if @region.save
			flash[:notice] = "Successfully created Region."
			redirect_to service_provider_region_path(@service_provider,@region)
		else
			render :new
		end
	end

	def edit
		@region = @service_provider.regions.find_by_id(params[:id])
		@region_details = @region.region_details.first
		respond_to do |format|
	      format.html
	      format.js { render_to_facebox }
	  end
	end

	def update
		@region = Region.find(params[:id])
		if @region.update_attributes(params[:region])
			flash[:notice] = "Successfully Updated Region."
			redirect_to service_provider_regions_path(@service_provider)
		else
			render :edit
		end
	end

  def show
    @region = @service_provider.regions.find_by_id(params[:id])
    @region_details = @region.region_details.order('pincode, city, state').paginate(:page => params[:page], :per_page =>100)
    @region_detail = @region.region_details.new
    @search_result = false
  end

  def detail_search
    @region = @service_provider.regions.find_by_id(params[:id])
    search_string = params[:q]
    @region_details = @region.region_details
    if search_string.present? && search_string.size > 2
      @region_details = case @region.region_type
                          when Region::PIN then @region_details.where('pincode like ?', "%#{search_string}%")
                          when Region::CITY then @region_details.where('city like ?', "%#{search_string}%")
                          when Region::STATE then @region_details.where('state like ?', "%#{search_string}%")
                          else @region_detail.where("1 = 2")
                        end
    else
      @region_details = @region_details.where("1 = 2")
    end
    @region_details = @region_details.order('pincode, city, state').limit(DEFAULT_SEARCH_PAGE_SIZE).all.paginate(page: 1, per_page: DEFAULT_SEARCH_PAGE_SIZE)
    @region_detail = @region.region_details.new
    @search_result = true
    render :show
  end

	def destroy
		@region = Region.find(params[:id])
		if @region.destroy
			flash[:notice] = "Successfully Deleted Region."
		else
			flash[:error] = @region.errors.present? ? @region.errors.full_messages.join(",") : "Region in use, cannot be deleted"
		end
		redirect_to service_provider_regions_path(@service_provider)
	end

	def add_region_details
		@region = @service_provider.regions.find_by_id(params[:region_detail][:region_id])
		@region_details = @region.region_details.order(id: :desc).paginate(:page => params[:page], :per_page =>100)
		@region_detail = @region.region_details.new(params[:region_detail])
		if @region_detail.save
			flash[:notice] = "Successfully added #{@region.region_type}"
			redirect_to service_provider_region_path(@service_provider,@region)
		else
			render :show
		end
	end

	def delete_details
		details = RegionDetail.find_by_id(params[:id])
		@region = @service_provider.regions.find_by_id(params[:region_id])
		details.destroy
		flash[:notice] = "Successfully Deleted"
		redirect_to service_provider_region_path(@service_provider,@region)
	end

	private

	def get_service_provider 
	    @service_provider_id = params[:service_provider_id].try(:to_i) || current_company.id

	    if (@service_provider_id == current_company.id) && 
	          (current_company.is_a?(ServiceProvider))
	      @service_provider = current_company
	      @vendor = false
	    else
	      @service_provider = current_company.vendors.find_by_id(@service_provider_id)
	      @partner = @service_provider
	      @vendor = true
	    end
	end
end
