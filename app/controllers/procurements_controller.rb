class ProcurementsController < DesktopController
  before_action :login_required
  before_action :set_menu_to_bookings, except: [:new_ba_add, :create_ba_add]
  before_action :get_requestable
  before_action :get_or_create_procurement_request, except: [:new_ba_add, :create_ba_add]
  #before_filter :login_required
  #before_filter :set_menu_to_bookings, except: [:new_ba_add, :create_ba_add]
  # before_filter :get_requestable
  #before_filter :get_or_create_procurement_request, except: [:new_ba_add, :create_ba_add]
  include ApplicationHelper

  def index
    @procurement_responses = @procurement_request.responses
    @quote     = @procurement_request
    @responses = @procurement_responses
    if @quote.is_booked
      redirect_to new_procurement_challan_path(@quote.booked_response)
    else
      redirect_to quote_responses_path(@procurement_request)
    end
  end

  def edit
    @response   = @procurement_request.responses.find(params[:id])
    @quote      = @procurement_request
    #@procurement_response.build_procurement_charge_line_items if @procurement_response.charge_line_items.blank?
    @charges    = @response.return_or_build_charge_line_items
    render_facebox_block
  end

  def update
    @response = @procurement_request.responses.find(params[:id])
    # if @procurement_response.update_attributes(params[:procurement_response])
    # if @procurement_response.update_procurement_charges(params)
    #if @response.update_charges(params[:procurement_response])
    if @response.update_charges(params[:quote_service_provider_response])
      redirect_to procurements_path(requestable_params(@requestable))
    else
      @charges    = @response.get_charge_line_items
      @charges    = @charges.present? ? @charges :
                    @response.return_or_build_charge_line_items
      render :action => 'edit'
    end
  end

  def reprocure
   @procurement_request.destroy
   redirect_to procurements_path(requestable_params(@requestable))
  end

  def new_ba_add
    @procurement_request = @requestable&.procurement_request
    get_or_create_procurement_request unless @procurement_request.present?
    respond_to do |format|
      format.html
      format.js { render_to_facebox }
    end
  end

  def create_ba_add
    service_provider = ServiceProvider.find_by_id(params[:quote][:service_provider_id])
    @procurement_request = Request.where(id: params[:id]).last
    get_or_create_procurement_request unless @procurement_request.present?
    begin
      Quote.transaction do
        if @procurement_request.book_response_now(service_provider)
          sp_response = @procurement_request.booked_response

          document = current_company.update_document_from_procurement_response(sp_response)
          if document.present?
            facility, is_primary_facility = contact_facility(sp_response)
            ba_email = facility&.contact_user_email
            ba_name = facility&.contact_user_name
            NotificationMailer.send_email_to_ba(@procurement_request, service_provider, ba_email, ba_name).deliver!
            @requestable.create_general_event({description: "BA: #{service_provider&.name} added.", creator_id: current_user.id})
            flash[:notice] = "Successfully updated BA details"
          else
            flash[:error] = "Could not add BA details. Invalid/Blank challan."
          end
          redirect_to manifest_path(@requestable&.id)
        else
          if @procurement_request.errors.present?
            flash[:error] = @procurement_request.errors.full_messages.join(",")
          else
            flash[:error] = "Could not add BA details"
          end
          render :action => 'new_ba_add'
        end
      end
    rescue ShipxException => exception
      flash[:error] = "#{exception}"
      render :action => 'new_ba_add'
    end
  end

  protected

  # TODO Fix security bug
  def get_requestable
    requestable_type = params[:requestable_type]
    # requestable_type.present? && requestable_type.downcase!
    unless REQUESTABLE_MODELS.include?(requestable_type)
      flash[:error] = "Sorry, it's not a valid url."
      redirect_back_or_default('/') 
    else
      requestable_id = params[:requestable_id]
      # Note: using eval here, so be very careful..
      model = eval requestable_type.camelize
      @requestable = model.find(requestable_id)
    end
  end

  def get_or_create_procurement_request
    if @requestable.is_a?(Quote) || @requestable.procurement_request.blank? 
      if @requestable.class.base_class.name == 'Manifest' && @requestable.truck_category_id.to_i.zero? && 
              (@requestable.service_option.blank? || @requestable.service_option.service.is_full_load)
        store_location
        flash[:error] = 'Please assign a vehicle type first.'
        redirect_to edit_manifest_path(@requestable)
      else
        Rails.logger.info "########## procurement|start|#{current_user.email}|#{Time.now}|#{@requestable.class.name}|#{@requestable.id}"
        if @requestable.is_a?(Quote) && @requestable.quote?
          response = @requestable.responses.find(params["response_id"]) if params["response_id"].present?
          @procurement_request = @requestable.build_new_procurement_request(nil, response, current_user)
        else
          @procurement_request = @requestable.build_new_procurement_request
        end
        @procurement_request.current_user = current_user if @procurement_request
        unless @procurement_request && @procurement_request.save
          flash[:error] = "Sorry, could not create procurement request."
          redirect_to @requestable.is_a?(Lr) ? consignment_path(@requestable) :  pickup_request_path(@requestable)
        end
      end
    else
      @procurement_request = @requestable.procurement_request
      if @procurement_request.requires_reprocurement?
        @procurement_request.destroy
        redirect_to procurements_path(requestable_params(@requestable))
      end
    end
  end

end