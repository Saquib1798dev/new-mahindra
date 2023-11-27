class SupportUtilsController < DesktopController
  def new
  end

  def index
    @support_utils = SupportUtil.where('creator_id = ? and created_at > ?',current_user.try(:id), 24.hours.ago).order("created_at DESC").limit(30).all
  end

  def import
    res = SupportUtil.importer(params[:support_type], params[:document], current_user, params[:shipper_id].to_i) if params[:document].present?
    flash[:error] = res if res.present? && res != true
    redirect_to support_utils_path
  end

  def download_import_sample
    file_name = params[:file].underscorize.split("/").join("_")
    file =  Dir["#{Rails.root.join('public','import_samples')}/*.*"].detect{ |f| File.basename(f,".*")==file_name}

    if file.present?
      send_data File.open(file).read, type: "application/xlsx", filename: "#{File.basename(file)}"
    else
      flash[:error] = "Sorry, no such file found for #{params[:file]}"
      redirect_to new_support_util_path
    end
  end

  def download_file
    send_file("#{Rails.root}/#{params[:file_location]}")
  end

end
