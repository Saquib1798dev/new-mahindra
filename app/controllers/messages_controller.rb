class MessagesController < DesktopController
  before_filter :set_menu_to_home
  before_filter :get_messageable, :only => [:new, :create, :show2, :remote_show, :task, :remote_task_update]
  before_filter :get_message,     :only => [:show2, :remote_show, :task, :remote_task_update]
  before_filter :get_received_message, :only => [:show, :update, :remote_update]

  def new
    @message  = @messageable.message_details.build(:sender_id => current_user.id)
    @message.body = @messageable.default_message_body if @messageable.respond_to?(:default_message_body)
    respond_to do |format|
      format.html
      format.js { render_to_facebox }
    end
  end

  def create
    @message  = @messageable.message_details.build(params[:message_detail])
    if @message.save
      flash[:notice] = "Successfully sent message."
      redirect_to messageable_path
    else
      render :action => 'new'
    end
  end

  # GET /messages
  def index
    @messages = current_user.received_messages.inbox
  end

  def inbox
    @received_messages = current_user.received_messages.inbox
    respond_to do |format|
      format.html
      format.js
    end
  end

  def outbox
    @sent_messages = current_user.sent_messages.outbox
    respond_to do |format|
      format.html
      format.js
    end
  end

  # GET /messages/1
  def show
    @message = current_user.received_messages.find(params[:id])
    @message.open! if @message.created?
  end

  def show2
  end

  # GET /messages/1
  def remote_show
  end

  # PUT /messages/1
  def update
    @message.class.shipx_transaction { update_state }
    respond_to do |format|
      format.html {
        if @message.class.shipx_transaction { @message.save! }
          if tt?
            redirect_to :action => "index"
          else
            redirect_to dashboard_path
          end
        else
          render :action => "show"
        end
      }
      format.js {
        @message.class.shipx_transaction { @message.save! }
        @message_detail = @message.message_detail
      }
    end
  end

  def remote_update
    @message.class.shipx_transaction do
      update_state
      @message.save!
    end
  end

  def remote_task_update
    @message.class.shipx_transaction do
      update_task
      @message.save!
    end
    @type = params[:type]
  end

  def task
    MessageDetail.shipx_transaction { update_task }
    respond_to do |format|
      format.html {
        if MessageDetail.shipx_transaction { @message.save! }
          if tt?
            redirect_to :action => "index"
          else
            redirect_to dashboard_path
          end
        else
          render :action => "show2"
        end
      }
      format.js { MessageDetail.shipx_transaction { @message.save! } }
    end
  end

  def inbox_search
    @search_result = true
    @display_query = params[:q]
    @referer = 'messages#inbox'
#    message_types = current_user.send(:system_privilege?) ? MessageDetail::MESSAGE_TYPES : current_user.privilege_group.try(:message_types).try(:message_types_list)
#    query = "(recipient:#{current_user.facility_id}) (#{message_types.map { |t| "'#{t}'" }.join(' OR ')}) #{params[:q]}"
#    search = ActsAsXapian::Search.new([ReceivedMessage], query, :limit => 100, :sort_by_ascending => false)
#    @received_messages = search.results.collect { |result| result[:model] }
    @received_messages = [] #removing search for in and out messages
    render :action => 'inbox'
  end

  def outbox_search
    @search_result = true
    @display_query = params[:q]
    @referer = 'messages#outbox'
#    query = "(sender:#{current_user.facility_id}) (#{current_user.privilege_group.try(:message_types).try(:message_types_list).map { |t| "'#{t}'" }.join(' OR ')}) #{params[:q]}"
#    search = ActsAsXapian::Search.new([SentMessage], query, :limit => 100, :sort_by_ascending => false)
#    @sent_messages = search.results.collect { |result| result[:model] }
    @sent_messages = [] # removing seatrch for in and out messages
    render :action => 'outbox'
  end
  protected

  def get_messageable
    messageable_type = params[:messageable_type]
    messageable_type = messageable_type.present? ? messageable_type.underscore : nil
    unless MESSAGEABLE_MODELS.include?(messageable_type)
      render "#{Rails.root.to_s}/public/404.html"
      #flash[:error] = "Sorry, it's not a valid url."
      #redirect_to_referer_or_default('/') and return 
    else
      messageable_id = params[:messageable_id]
      model_name   = messageable_type.camelize
      if model_name == 'User'
        @messageable = User.find(messageable_id) #TODO is it secure?
      elsif (model_name == 'Shipper' || model_name == 'ServiceProvider')
        @messageable = Company.find(messageable_id)
      else
        @messageable = current_user.find_record(model_name, messageable_id)
      end
      if @messageable.blank?
        render "#{Rails.root.to_s}/public/404.html"
      end
    end
  end

  def get_message
    @message = @messageable.message_details.find(params[:id])
    if !@message.visible_to?(current_company.id)
      flash[:notice] = "Sorry, that is not a valid url."
      redirect_to messageable_path
    end
  end

  def get_received_message
    @message = current_user.facility.received_messages.find(params[:id])
    if @message.blank?
      flash[:notice] = "Sorry, that is not a valid url."
      respond_to do |format|
       format.html { redirect_to inbox_messages_path }
       format.js { js_redirect_to inbox_messages_path }
      end
    end
  end

  def request_referer
    if request.referer.present?
      request.referer.split('/').last == 'messages' ? nil : request.referer
    else
      nil
    end
  end

  def messageable_path
    request_referer || messageable_link(@messageable) || '/'
  end

  def update_state
    @message = current_user.facility.received_messages.find(params[:id])
    if params[:state] == 'archive'
      @message.close if !@message.closed?
    elsif params[:state] == 'unarchive'
      @message.open
    elsif params[:yank] == 'true'
      @message.yanker = current_user
      @message.yank
    elsif params[:yank] == 'false'
      @message.release
    end
  end

  def update_task
    @message.state_updater = current_user
    @message.state_updated_at = Time.current
    if params[:state] == 'start'
      @message.start if @message.created?
    elsif params[:state] == 'finish'
      @message.close if !@message.closed?
    end
  end

end
