class EFLNotifier
  class << self
    def params
      return @params if @params
      _params = Hash.new
      begin
        _params = YAML.load_file('app/custom_extensions/efl_params.yml')
      rescue 
        puts("########## Unable to load efl integration config")
        Rails.logger.warn("########## Unable to load efl integration config")
      end
      @params = _params[:efl].presence || {}
    end

    def url
      params[:url]
    end
  end

  def notify_event(event)
    Rails.logger.info("EFL: start notification for #{event.try(:id)} #{event.try(:event_type)} #{event.try(:eventable_type)} #{event.try(:eventable_id)}")
    res = EFLNotifier::Notify.new(event).notify
    Rails.logger.info("EFL: end notification for #{event.try(:id)} #{event.try(:event_type)} #{event.try(:eventable_type)} #{event.try(:eventable_id)}")
    res
  end
end

class EFLNotifier::Notify
  attr_accessor :event, :eventable
  EVENT_TYPE_MAP = { Event::DELIVERED => "DL",
                     Event::DELIVERY_ATTEMPT_FAILED => "DAF",
                     Event::CANCELED => "CN",
                     Event::OUT_FOR_DELIVERY => "OD",
                     Event::DISPATCHED => "PU"
                   }

  def initialize(event)
    @event = event
    @eventable = event.try(:eventable)
    @eventable = @eventable.try(:master_lr) if @eventable.respond_to?(:master_lr)
  end

  def notify
    return unless notify?
    Rails.logger.info("EFL: start webservice call for #{log_identifier} @ #{Time.current}")
    res = HttpSender.new(EFLNotifier.url, false).post_json(payload) 
    Rails.logger.info("EFL: api response for #{log_identifier} #{res.try(:code)} #{res.try(:body)} @ #{Time.current}")
    raise ShipxException.new("EFL: Unable to send notification #{log_identifier} #{res.try(:code)} #{res.try(:body)}", self) if raise_exception?(res)
    res
  end

  private

  def notify?
    event.present? && eventable.present? && eventable.is_a?(Lr) && event_type_indicator.present?
  end

  def eventable_id
    @eventable_id ||= eventable.try(:id)
  end

  def eventable_number
    @eventable_number ||= eventable.try(:number)
  end

  def event_type
    @event_type ||= event.try(:event_type)
  end

  def delivery_order
    @delivery_order ||= eventable.try(:ref1)
  end

  def lr_date
    @lr_date ||= eventable.try(:ready_for_pickup_at).try(:strftime, '%Y%m%d')
  end

  def event_type_indicator
    @event_type_indicator ||= EVENT_TYPE_MAP[event_type]
  end

  def event_time_stamp
    @event_time_stamp ||= event.try(:occurred_at) || event.try(:created_at) || Time.current
  end

  def event_date
    @event_date ||= event_time_stamp.try(:strftime, '%Y%m%d')
  end

  def event_time
    @event_time ||= event_time_stamp.try(:strftime, "%H:%M:%S")
  end

  def event_remarks
    @event_remarks ||= event.try(:description).presence || event_type.titleize
  end

  def payload
    #{ "ns1:ZFM_RFC_DELIVERY": { "IS_HCI_DELIVERY": { "DL_DOC_NO": "0010000004", "LR_NO": "545689", "LR_DATE": "20191001", "DL_DOC_STATUS": "DL", "EVENT_DT": "20191001", "EVENT_TIME": "11:58:44", "REMARKS": "" } } 
    actual_data = Hash.new.tap do |hash|
                    hash["DL_DOC_NO"] = delivery_order
                    hash["LR_NO"] = eventable_number
                    hash["LR_DATE"] = lr_date
                    hash["DL_DOC_STATUS"] = event_type_indicator
                    hash["EVENT_DT"] = event_date
                    hash["EVENT_TIME"] = event_time
                    hash["REMARKS"] = event_remarks
                  end
    { "ns1:ZFM_RFC_DELIVERY": { "IS_HCI_DELIVERY": actual_data } }.to_json
  end

  def log_identifier
    "#{eventable_id} #{eventable_number} #{event_type}"
  end

  def raise_exception?(res)
    !res.respond_to?(:code) || res.code != "200"
  end
end
