class ImportTranslationsController < DesktopController
	before_action :login_required
	before_action :get_service_provider
	def index
		@templates = current_company.import_translation_headers
	end

	def new
		@template = @service_provider.import_translation_headers.build
		respond_to do |format|
	      format.html
	      format.js { render_to_facebox }
	    end
	end

	def edit
		@template = ImportTranslationHeader.find_by_id(params[:id])
		respond_to do |format|
	      format.html
	      format.js { render_to_facebox }
	    end
	end

	def update
		@template = ImportTranslationHeader.find_by_id(params[:id])
		if @template.update_attributes(params[:import_translation_header])
			flash[:notice] = "Successfully updated the Translation."
			redirect_to import_translations_path
		else
			render :edit
		end
	end

	def destroy
		@template = ImportTranslationHeader.find_by_id(params[:id])
		if @template.destroy
			flash[:notice] = "Successfully deleted the Translation"
			redirect_to import_translations_path
		else
			render :new
		end
	end

	def new_detail
		@template = ImportTranslationHeader.find_by_id(params[:id])
		@detail = @template.import_translation_details.build
		respond_to do |format|
	      format.html
	      format.js { render_to_facebox }
	    end
	end

	def edit_detail
		@detail = ImportTranslationDetail.find_by_id(params[:id])
		@template = @detail.import_translation_header
		respond_to do |format|
	      format.html
	      format.js { render_to_facebox }
	    end
	end

	def add_detail
		@template = ImportTranslationHeader.find_by_id(params[:id])
		@detail = @template.import_translation_details.build(params[:import_translation_detail])
		if @detail.save
			flash[:notice] = "Successfully created the Detail."
			redirect_to import_translation_path(@template)
		else
			render :new_detail
		end
	end

	def update_detail
		@detail = ImportTranslationDetail.find_by_id(params[:id])
		@template = @detail.import_translation_header
		if @detail.update_attributes(params[:import_translation_detail])
			flash[:notice] = "Successfully updated the Detail."
			redirect_to import_translation_path(@template)
		else
			render :edit_detail
		end
	end

	def delete_detail
		@detail = ImportTranslationDetail.find_by_id(params[:id])
		@template = @detail.import_translation_header
		if @detail.destroy
			flash[:notice] = "Successfully deleted the Detail"
			redirect_to import_translation_path(@template)
		else
			render :new
		end
	end

	def show
		@template = current_company.import_translation_headers.find_by_id(params[:id])
		respond_to do |format|
	      format.html
	    end
	end

	def create
		@template = @service_provider.import_translation_headers.new(params[:import_translation_header])
		if @template.save
			flash[:notice] = "Successfully created Import Translation."
			redirect_to import_translations_path
		else
			render :new
		end
	end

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
