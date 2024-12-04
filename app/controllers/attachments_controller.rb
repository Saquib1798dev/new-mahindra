# == Schema Information
#
# Table name: attachments
#
#  id                    :integer          not null, primary key
#  document_file_name    :string(255)
#  document_content_type :string(255)
#  document_file_size    :integer
#  document_updated_at   :datetime
#  document_type         :string(255)
#  attachable_id         :integer
#  attachable_type       :string(255)
#  creator_id            :integer
#  updater_id            :integer
#  created_at            :datetime
#  updated_at            :datetime
#
# Indexes
#
#  index_attachments_on_attachable_type_and_attachable_id  (attachable_type,attachable_id)
#

class AttachmentsController < DesktopController
  before_action :get_attachable, :except => [:sp_new, :sp_create, :verify_attachment, :modify_verification_status, :view_verification_status, :fetch_attachment_event]
  before_action :only => [:verify_attachment, :modify_verification_status] {|c| c.authorize_filter(:can_verify_attachments) }
  before_action :only => [:new, :create]  {|c| c.authorize_filter(nil, skip_check=true)}
  before_action :get_attachment, :only => [:edit, :update, :destroy]
  before_action :get_attachment_by_id, :only => [:modify_verification_status, :view_verification_status]

  def new
    @attachment  = @attachable.attachments.build
    render_facebox_block
  end

  def create
    @attachment  = @attachable.attachments.build(params[:attachment])
    if @attachment.save_and_create_pod_event
      flash[:notice] = "Document was attached successfully."
      redirect_to params[:return_url].present? ? params[:return_url] : request.referer
    else
      flash[:error] = "Sorry, could not attach document, please try again."
      render :action => 'new'
    end
  end

  def sp_new
    @challan,@attachable = current_company.sp_challan_and_consignment(params[:challan_id],params[:attachable_id])
    @attachment  = @attachable.attachments.build
    render_facebox_block
  end

  def sp_create
    @challan,@attachable = current_company.sp_challan_and_consignment(params[:challan_id],params[:attachable_id])
    @attachment  = @attachable.attachments.build(params[:attachment])
    if @attachment.save_and_create_pod_event
      flash[:notice] = "Document was attached successfully."
      if @challan.fetch_lrs.size == 1
        redirect_to procurement_challan_path(@challan.response,@challan)
      else
        redirect_to list_lrs_procurement_challan_path(@challan.response,@challan)
      end
    else
      flash[:error] = "Sorry, could not attach document, please try again."
      @attachment  = @attachable.attachments.build
      render :action => 'sp_new'
    end
  end

  def fetch_attachment_event
    @fetched_events = Event.where(eventable_id: params[:id], eventable_type: "Attachment")
    respond_to do |format|
      format.js { render_to_facebox :template => "/common_partials/_events" }
    end
  end

  def edit
    render_facebox_block
  end

  def update
    if @attachment.update_attributes(params[:attachment])
      flash[:notice] = "Document updated."
      redirect_to request.referer
    else
      flash[:error] = "Sorry, could not update document, please try again."
      render :action => 'edit'
    end
  end

  def destroy
    respond_to do |format|
      if @attachment.destroy_attachment
        format.html { flash[:notice] = "Deleted attachment."; redirect_to attachable_path }
        format.js
      else
        flash[:error] = "Failed to delete attachment."
        format.html { redirect_to attachable_path }
        format.js { js_redirect_to(attachable_path) }
      end
    end
  end

  def verify_attachment
    @invoice = Invoice.find_by_id(params[:invoice_id])
    set_invoice_type_for_navigation
  end

  def view_verification_status
    set_invoice_type_for_navigation
    render_facebox_block
  end

  def modify_verification_status
    set_invoice_type_for_navigation
    is_confirm = params[:_action] == "confirm"

    verified_by = is_confirm ? current_user.try(:name) : nil
    _flag = is_confirm ? @attachment.update_attributes(is_verified: is_confirm, verified_by: verified_by) : @attachment.try(:destroy)

    if _flag
      flash[:notice] = "Attachment #{is_confirm ? 'Confirmed' : 'Rejected'}"
    else
      flash[:error]  = "#{is_confirm ? 'Confirmation' : 'Rejection'} failed"
    end
    redirect_to verify_attachment_attachments_path(invoice_id: params[:invoice_id], type: @invoice_type)
  end

  protected
  def set_invoice_type_for_navigation
    @invoice_type = params[:type].present? && params[:type] == CUSTOMER ? CUSTOMER : VENDOR
  end

  def get_attachment_by_id
    if params[:id].present?
      @attachment = Attachment.find_by_id(params[:id])
    else
      render "#{Rails.root.to_s}/public/404.html"      
    end
  end

  def get_attachable
    attachable_type = params[:attachable_type].try(:underscore)
    unless ATTACHABLE_MODELS.include?(attachable_type)
      render "#{Rails.root.to_s}/public/404.html"
    else
      attachable_id = params[:attachable_id]
      model_name    = attachable_type.camelize
      @attachable   = current_user.find_record(model_name, attachable_id)
      if @attachable.blank?
        render "#{Rails.root.to_s}/public/404.html"
      end
    end
  end

  def request_referer
    if request.referer.present?
      request.referer.split('/').last == 'attachments' ? nil : request.referer
    else
      nil
    end
  end


  def attachable_path
    e_path = nil
    attachable = @attachment.attachable
    if attachable.is_a?(Quote) && attachable.is_booked
      e_path = bookings_quotes_path
    elsif attachable.is_a?(Quote)
      e_path = quotes_path
    elsif attachable.is_a?(Challan)
      e_path = procurement_challan_path(attachable.response_id, attachable)
    elsif attachable.is_a?(Lr)
      e_path = consignment_path(attachable)
    elsif attachable.is_a?(Invoice)
      e_path = invoice_path(attachable)
    elsif attachable.is_a?(ProposalRequest)
      e_path = proposal_requests_path
    elsif attachable.is_a?(ProposalRequestHeader)
      e_path = rfp_header_path(attachable)
    elsif attachable.is_a?(QuoteServiceProviderResponse)
      e_path = correct_request_response_path(attachable.try(:request), attachable)
    elsif attachable.is_a?(TemplateMaster)
      e_path = admin_template_master_path(attachable)
    else
      e_path = @attachment.attachable
    end
    #request_referer || e_path || '/'
    e_path || '/'
  end

  def get_attachment
    @attachment = @attachable.attachments.find(params[:id])
    if @attachment.blank?
      render "#{Rails.root.to_s}/public/404.html"
    end
  end

end
