# == Schema Information
#
# Table name: file_uploads
#
#  id                    :integer          not null, primary key
#  document_file_name    :string(255)
#  document_content_type :string(255)
#  document_file_size    :integer
#  document_updated_at   :datetime
#  action                :string(255)
#  status                :string(15)
#  shipper_id            :integer
#  creator_id            :integer
#  updater_id            :integer
#  created_at            :datetime
#  updated_at            :datetime
#  error_file_path       :string(255)
#
class FileUploadsController < DesktopController
  before_action :only => [:create, :index, :new, :translation_templates ]  {|c| c.authorize_filter(nil, skip_check=true)}

  def index
    @file_uploads = FileUpload.where('creator_id = ? and created_at > ?',current_user.try(:id), 24.hours.ago).order("created_at DESC").limit(30).all
  end

  def new
    @file_upload  = FileUpload.new
    render_facebox_block
  end

  def translation_templates
    trns = current_company.import_translation_headers.where(import_type: params[:import_type])
    render json: trns.map{|tr| {id:tr.id ,name: tr.template_name}}
  end

  def create
    @file_upload  = FileUpload.new(params[:file_upload])
    @file_upload.status = FileUpload::FILE_UPLOAD_STATUS_INITIAL
    @file_upload.current_user = @current_user

    if @file_upload.save
      sp_id = params["file_upload"]["service_provider_id"]
      file_upload = @file_upload
      Rails.logger.info("before the if statement-FileUploadProcessorWorker-xxxx")
      if SidekiqWorker.is_worker_active?(FileUploadProcessorWorker) &&  @file_upload.delayed_queue == 'master'
        Rails.logger.info("after the statement-FileUploadProcessorWorker-xxxx")
        FileUploadProcessorWorker.set(queue: @file_upload.delayed_queue).perform_async(@file_upload.id,true,current_user.id,sp_id)
      else
        Rails.logger.info("delayed job for file upload-file upload delayed job and not sidekiq")
        @file_upload.send_later_with_options({queue: @file_upload.delayed_queue}, :process_uploaded_file, true, current_user, sp_id, file_upload)
      end
      flash[:notice] = "Successfully accepted file for processing."
      redirect_to new_file_upload_path(upload_type: params[:upload_type])
    else
      # flash[:error] = "Sorry, could not upload file, please try again."
      # redirect_to new_file_upload_path(upload_type: params[:upload_type], reference_id: params[:file_upload][:reference_id])
      render :action => 'new', upload_type: params[:upload_type], reference_id: params[:file_upload][:reference_id]
    end
  end

  def download_import_sample
    file_name = params[:file].underscorize.split("/").join("_")
    file =  Dir["#{Rails.root.join('public','import_samples')}/*.*"].detect{ |f| File.basename(f,".*")==file_name}

    if file.present?
      send_data File.open(file).read, type: "application/xlsx", filename: "#{File.basename(file)}"
    else
      flash[:error] = "Sorry, no such file found for #{params[:file]}"
      redirect_to new_file_upload_path
    end
  end

  def event_details
    @file_upload  = FileUpload.where(creator_id: current_user.id).where(id: params[:id]).last
    render_facebox_block
  end

  def get_all_events
    @file_upload  = FileUpload.where(creator_id: current_user.id).where(id: params[:id]).last
    @events = @file_upload.all_events
    respond_to do |format|
      format.js
    end
   end

end
