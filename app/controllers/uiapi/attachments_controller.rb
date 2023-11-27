class Uiapi::AttachmentsController < Uiapi::UiapisController
  before_filter :get_attachable
  before_filter :only => [:verify_attachment, :modify_verification_status] {|c| c.authorize_filter(:can_verify_attachments) }
  before_filter :only => [:new, :create]  {|c| c.authorize_filter(nil, skip_check=true)}
  before_filter :get_attachment, :only => [:edit, :update, :destroy]
  
  
  def create
    if params[:document_type].present? && params[:document]!= "null" #null string is returned when no file is selected
      attachment = {:document => params[:document], :document_type =>params[:document_type]} 
      @attachment  = @attachable.attachments.build(attachment) if attachment.present?
      respond_to do |format|
        if @attachment.present? && @attachment.save
          format.json {render json: {attachment: {id: @attachment.id, document_url: @attachment.document_url, thumbnail_uri: @attachment.thumbnail_uri, created_by: User.find_by_id(@attachment.creator_id).try(:name), created_at: @attachment.created_at, document_type: @attachment.document_type, is_verified: @attachment.is_verified, verifiable: Attachment::VERIFIABLE_DOC_TYPES.include?(@attachment.document_type), verified_by: @attachment&.verified_by ,can_user_delete_attachment: current_user&.can_user_manage_attachment?(@attachment) } }, status: :ok }
        else
          format.json {render json: {exception: @attachment.errors.full_messages}, status: :unprocessable_entity}
        end
      end
    else
      respond_to do |format|
        format.json {render json: {exception: {message: "Please select a document to be attached."}}, status: :unprocessable_entity}
      end
    end
  end

  def destroy
    respond_to do |format|
      if @attachment.destroy_attachment
        format.json {render json: {response: {message: "Successfully deleted attachment."} }, status: :ok }
      else
        format.json {render json: {exception: @attachment.errors.full_messages }, status: :unprocessable_entity}
      end
    end
  end
  def get_document_type_list
    company_id = params[:company_id].presence || current_company.try(:id)
    respond_to do |format|
      format.json { render json:{document_type_list: Attachment.document_type_list(@attachable, company_id)} }
    end

  end

  protected
  def get_attachable
   attachable_type = params[:attachable_type].try(:underscore)
   unless ATTACHABLE_MODELS.include?(attachable_type)
    respond_to do |format|
      format.json {render json: {exception: {message: "Unable to find attachable type!"} }, status: :not_found}
    end
   else
    attachable_id = params[:attachable_id]
    model_name    = attachable_type.camelize
    @attachable   = current_user.find_record(model_name, attachable_id)
    if @attachable.blank?
      respond_to do |format|
        format.json {render json: {exception: {message: "Unable to find attachable type!"}}, status: :not_found}
      end
    end
   end
 end
 def get_attachment
    @attachment = @attachable.attachments.find(params[:id])
    if @attachment.blank?
      respond_to do |format|
        format.json {render json: {exception: {message: "Sorry, unable to find attachment!"}}, status: :not_found}
      end
    end
 end
end