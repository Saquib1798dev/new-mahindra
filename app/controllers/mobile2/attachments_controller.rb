class Mobile2::AttachmentsController < Mobile2::Mobile2Controller
       layout 'mobile2'
       before_filter :get_attachable
       before_filter :get_attachment, :only => [:destroy]

    def new
      @attachment  = @attachable.attachments.build
      params[:return_url] = params[:return_url].presence || request.referer
    end

    def create
      if params[:images].present?
         params[:attachment][:document] = parse_image_data(params[:images].first)
      end
      params[:return_url] = params[:return_url].presence || request.referer
      document = params[:attachment].present? && params[:attachment][:document] || params[:images]
      if document.nil?
        @attachment  = @attachable.attachments.build
        flash[:error] = "Nothing attached"
        render :action=> 'new'
      else
        @attachment  = @attachable.attachments.build(params[:attachment])
        attachable_type = params[:attachable_type]
        if @attachment.save_and_create_pod_event
          flash[:notice] = "Document was attached successfully."
          redirect_to  mobile2_attachments_new_path(:attachable_type => attachable_type, :attachable_id => @attachable.id, return_url: params[:return_url])
        else
          @attachment.errors.delete(:document_file_size)
          msg = @attachment.errors.messages
         _msg = msg.present? ? msg[:document].try(:[], 0) : "" 
          flash[:error] = "Sorry, could not attach document,#{_msg}."
          render :action => 'new'
        end
      end
    end

    def parse_image_data(base64_image)
    base64_image = base64_image.split(",")
    referer, filename, org_content_type, attr_name, = base64_image[0..3]
    base64_image = base64_image[4..-1].join(',')
    in_content_type, encoding, string = base64_image.split(/[:;,]/)[1..3]
    ref = referer.gsub!('update', 'record')
    @referer = ref.presence || referer
    @tempfile = Tempfile.new(filename)
    @tempfile.binmode
    @tempfile.write Base64.decode64(string)
    @tempfile.rewind
    # for security we want the actual content type, not just what was passed in
    # content_type = `file --mime -b #{@tempfile.path}`.split(";")[0]
    content_type = MIME::Types.type_for("#{filename}").first&.content_type
    headers      = "Content-Disposition: form-data; name=\"#{attr_name}\"; filename=\"#{filename}\"\r\nContent-Type: #{org_content_type}\r\n"

    # we will also add the extension ourselves based on the above
    # if it's not gif/jpeg/png, it will fail the validation in the upload model
    extension = content_type.to_s.match(/gif|jpeg|png/).to_s
    ActionDispatch::Http::UploadedFile.new({
      headers: headers,
      tempfile: @tempfile,
      content_type: content_type.presence || org_content_type,
      filename: filename
    })
  end

  def destroy
    params[:return_url] = params[:return_url].presence || request.referer
    attachable_type = params[:attachable_type] == "Vehicle" ? "Vehicle" : params[:attachable_type] == "Lr" ? "Lr" : "Challan"
    if @attachment.destroy_attachment
      flash[:notice] = "Deleted attachment."
    else
      flash[:error] = "Failed to delete attachment."
    end
    redirect_to  mobile2_attachments_new_path(:attachable_type => attachable_type, :attachable_id => @attachable.id, return_url: params[:return_url])
  end

  protected
    def get_attachable
      attachable_type = params[:attachable_type].try(:underscore)
      unless ATTACHABLE_MODELS.include?(attachable_type)
        flash[:error] = "Failed to delete attachment."
        render :action=>"new"
      else
        attachable_id = params[:attachable_id]
        model_name    = attachable_type.camelize
        @attachable   = current_user.find_record(model_name, attachable_id)
       if @attachable.blank?
        render "Cannot find " + model_name
       end
      end
    end

  def get_attachment
    @attachment = @attachable.attachments.find(params[:id])
    if @attachment.blank?
      render "#{Rails.root.to_s}/public/404.html"
    end
   end
end
