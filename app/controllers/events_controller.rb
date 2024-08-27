# == Schema Information
#
# Table name: events
#
#  id                         :integer          not null, primary key
#  eventable_type             :string(255)
#  eventable_id               :integer
#  description                :string(255)
#  event_severity             :string(255)
#  creator_id                 :integer
#  updater_id                 :integer
#  created_at                 :datetime
#  updated_at                 :datetime
#  event_type                 :string(50)
#  reported_by                :string(100)
#  event_location             :string(100)
#  occurred_at                :datetime
#  event_location_facility_id :integer
#  event_master_record_id     :integer
#  is_notifiable              :boolean          default(FALSE)
#  temperature                :float
#  lat                        :decimal(10, 7)
#  lng                        :decimal(10, 7)
#
# Indexes
#
#  index_events_on_eventable_id_and_eventable_type  (eventable_id,eventable_type)
#

class EventsController < DesktopController
  before_filter :set_menu_to_bookings
  before_filter :get_eventable
  before_filter :only => [:create, :new, :index]  {|c| c.authorize_filter(nil, skip_check=true)}

  def new
    @event  = build_new_event(@eventable)
    render_facebox_block
  end

  def create
    @event  = @eventable.events.build(params[:event])
    if @event.valid? && @event.save!
      @event.update_lat_lng_for_intransit if @event.eventable_type == "Manifest" && @event.event_type == Event::IN_TRANSIT 
      flash[:notice] = "Successfully recorded event update."
      if params[:mobile2].present? 
        redirect_to eventable_entry_form_mobile2_manifests_path
      else
        redirect_to eventable_path
      end
    elsif params[:mobile2].present?
      flash[:error] =  @event.errors.full_messages.join(', ')
      redirect_to eventable_path
    else
      render :action => 'new'
    end
  end

  def notification_audits
    @event = @eventable.events.find(params[:id])
    @notification_audits = @event.event_notification_audits
  end

  def get_event_facilities
    event_master_record_id = params[:event_master_record_id]
    event_type             = params[:event_type]
    eventable_type         = params[:eventable_type]
    emr = EventMasterRecord.selectable_by_type(eventable_type).where(id: event_master_record_id).last
    event_facilities = @eventable.event_location_facility_list(current_user, emr&.name)
    if event_facilities.present?
      render json: event_facilities
    else
      render :nothing => true, :status => 200
    end
  end

  protected

  def get_eventable
    eventable_type = params[:eventable_type]
    eventable_type.present? #&& eventable_type.downcase!
    unless EVENTABLE_MODELS.include?(eventable_type.underscore)
        render "#{Rails.root.to_s}/public/404.html"
    else
      eventable_id = params[:eventable_id]
      model_name   = eventable_type.camelize
      @eventable   = current_user.find_record(model_name, eventable_id)
      if @eventable.nil?
        render "#{Rails.root.to_s}/public/404.html"
      end
    end
  end

  def request_referer
    if request.referer.present?
      #request[:controller] == 'events' ? nil : request.referer
      request.referer.split('/').last.match(/^events(\?|$)/) ? nil : request.referer
    else
      nil
    end
  end


  def eventable_path
    e_path = nil
    if @eventable.is_a?(Quote) && @eventable.is_booked
      e_path = bookings_quotes_path
    elsif @eventable.is_a?(Quote)
      e_path = quotes_path
    elsif @eventable.is_a?(Challan)
      e_path = procurement_challan_path(@eventable.response_id, @eventable)
    elsif @eventable.is_a?(Lr)
      e_path = consignment_path(@eventable)
    elsif @eventable.is_a?(ProposalRequest)
      e_path = proposal_requests_path
    elsif @eventable.is_a?(Manifest)
      e_path = manifest_path(@eventable)
    else
      e_path = @eventable
    end
    request_referer || e_path || '/'
  end

end
