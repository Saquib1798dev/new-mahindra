class Admin::ResponsesController < DesktopController
  before_filter :get_quote
  before_filter :admin_login_required

  before_filter :set_menu_to_quotes, :except => [:book, :process_booking]
  before_filter :set_menu_to_bookings, :only => [:book, :process_booking]

  def index
    @responses = @quote.quote_service_provider_responses.all

    respond_to do |format|
      format.html # index.html.erb
      format.xml { render :xml => @responses }
    end
  end

  def show
    set_menu_to_bookings if request.referer && request.referer.split('/').last == "bookings"
    @response = @quote.quote_service_provider_responses.find(params[:id])

    respond_to do |format|
      format.html # show.html.erb
      format.xml { render :xml => @response }
    end
  end

  def new
    template_name = params[:template_name]
    @response = @quote.quote_service_provider_responses.new(:service_provider_id => params[:service_provider_id])
    choose_and_render_response_template(@quote, "new", template_name) # defined in application_controller
  end

  def edit
    template_name = params[:template_name]
    @response = @quote.quote_service_provider_responses.find(params[:id])
    choose_and_render_response_template(@quote, "edit", template_name)
  end

  def create
    # FIXME: bad, bad..
    @response = @quote.quote_service_provider_responses.create(:service_provider_id => params[:hidden_service_provider_id])

    if @response.update_rfq_charges(params)
      flash[:notice] = 'Response was successfully created.'
      redirect_to admin_quote_response_path(@quote, @response)
      render :xml => @response, :status => :created, :location => admin_quote_response_path(@quote, @response)
    else
      new_map(zoom_level=4)
      show_directions(@quote.origin, @quote.destination)
      template_name = params[:template_name]
      choose_and_render_response_template(@quote, "new", template_name)
    end
  end

  def update
    @response = @quote.quote_service_provider_responses.find(params[:id])

    if @response.update_rfq_charges(params)
      flash[:notice] = 'Response was successfully updated.'
      redirect_to admin_quote_response_path(@quote, @response)
    else
      new_map(zoom_level=4)
      show_directions(@quote.origin, @quote.destination)
      template_name = params[:template_name]
      choose_and_render_response_template(@quote, "edit", template_name)
    end
  end

  def destroy
    @response = @quote.quote_service_provider_responses.find(params[:id])
    @response.destroy

    respond_to do |format|
      format.html { redirect_to(quote_responses_path(@quote)) }
      format.xml { head :ok }
    end
  end

  def book
    @response = @quote.quote_service_provider_responses.find(params[:id])
  end

  #TODO simplify this
  def process_booking_form
    @response = @quote.quote_service_provider_responses.find(params[:id])
    begin
      if @quote.process_booking_form_and_update(params[:quote]) &&
         @quote.book(@response)
        flash[:notice] = "Booking confirmed"
        redirect_to admin_quote_response_path(@quote, @response)
      else
        flash[:error] = "Error in processing"
        render :action => "book"
      end
    rescue ShipxException => exception
      # FIXME This should ideally be a new exception class.
      if exception.culprit == "QuoteDoubleBookingException"
        flash[:error] = "Quote is already booked"
        redirect_back_or_default admin_quotes_path
      else
        raise exception
      end
    end
  end

  private

  def get_quote
    @quote = Quote.find(params[:quote_id]) 
  end

end
