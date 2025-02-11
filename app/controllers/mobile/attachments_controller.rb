module Mobile
  class AttachmentsController < MobileController 
    before_action :get_attachable

    def new
      @attachment  = @attachable.attachments.build
    end

    def create
      document = params[:attachment].present? && params[:attachment][:document] || params[:images]
      if document.nil?
        @attachment  = @attachable.attachments.build
        flash[:error] = "Nothing attached" 
        render :action=> 'new'
      else
        params[:attachment][:document] = parse_image_data(params[:images].first) if params[:images].present?
        @attachment  = @attachable.attachments.build(params[:attachment])
        if save_and_create_pod_event(@attachment)
          flash[:notice] = "Document was attached successfully."
          if @referer.present?
           redirect_to @referer
          else
           redirect_back_or_default(mobile_dashboard_path)
          end
        else
          flash[:error] = "Sorry, could not attach document, please try again."
          render :action => 'new' 
        end
      end
    end

  protected
    def get_attachable
      attachable_type = params[:attachable_type].try(:underscore)
      unless ATTACHABLE_MODELS.include?(attachable_type)
        flash[:error] = "Cannot attach any image for " + attachable_type 
        render :action=>"new"
      else
        attachable_id = params[:attachable_id]
        model_name    = attachable_type.camelize
        @attachable   = current_user.find_record(model_name, attachable_id)
        @attachable   = current_user.find_deliverable_consignment_by_id(attachable_id) if @attachable.blank? && model_name == 'Lr'
        if @attachable.blank?
          flash[:error] = "Cannot find " + model_name
          redirect_back_or_default(mobile_dashboard_path)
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
      content_type = `file --mime -b #{@tempfile.path}`.split(";")[0]
      headers      = "Content-Disposition: form-data; name=\"#{attr_name}\"; filename=\"#{filename}\"\r\nContent-Type: #{org_content_type}\r\n"

      # we will also add the extension ourselves based on the above
      # if it's not gif/jpeg/png, it will fail the validation in the upload model
      extension = content_type.match(/gif|jpeg|png/).to_s

      ActionDispatch::Http::UploadedFile.new({
        headers: headers,
        tempfile: @tempfile,
        content_type: content_type || org_content_type,
        filename: filename
      })
    end

    def save_and_create_pod_event(attachment)
      Attachment.shipx_transaction do
        attachment.save!
        if @attachable.is_a?(Lr) && params[:attachment][:document_type] == "POD"
          @attachable.events.create!(:creator_id => current_user.try(:id),
                                     :event_master_record_id => EventMasterRecord.find_by_entity_type_and_name(@attachable.class.name, Event::POD_COPY_RECEIVED).try(:id),
                                     :occurred_at => Time.current,
                                     :location_type => 'event_facility',
                                     :event_location_facility_id => current_user.try(:facility).try(:id),
                                     :event_location => current_user.try(:facility).try(:name),
                                     :description => 'Scanned POD Copy Received')
        end
      end
    end
  end
end

