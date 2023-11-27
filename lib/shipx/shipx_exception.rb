class ShipxException < StandardError
  attr_accessor :culprit, :type, :details

  def initialize(message, culprit, type = :internal, details = nil)
    @culprit  = culprit
    @type    = type
    @details = details
    super(message)
  end
end

class CompanyInvalidException < ActiveRecord::Rollback
end

class APIError < StandardError
  RecordNotFound = 404
  RecordInvalid = 412
  Forbidden = 403
  SystemError = 500
  VALID_STATUSES = [RecordNotFound, RecordInvalid, SystemError, Forbidden]

  UNKNOWN_ERROR_CODE = "API00001"
  UNKNOWN_ERROR_MSG = "Unknown error. Please report to supervisor"
  SYSTEM_ERROR_MSG = "System Error. Please report to supervisor"

  attr_reader :code, :status

  def initialize(options={})
    @status = VALID_STATUSES.include?(options[:status]) ? options[:status] : SystemError
    @code = options[:code].presence || UNKNOWN_ERROR_CODE
    super(options[:message].presence || UNKNOWN_ERROR_MSG)
  end

  def unknown?
    code == UNKNOWN_ERROR_CODE
  end

end

class APIExceptionWrapper
  attr_reader :status, :exception

  def initialize(exception)
    @exception = exception.presence || APIError.new(message: "Unknown Exception", code: APIError::UNKNOWN_ERROR_CODE, status: APIError::SystemError)
    set_status
    log!
  end

  def json(root = 'exception')
    Hash[root.present? ? root : 'exception', exception_hash].as_json
  end

  def xml(root = 'exception')
    exception_hash.to_xml(:root => root.present? ? root : 'exception')
  end

  private
  def set_status
    @status = case
              when exception.is_a?(APIError) then exception.status
              when exception.is_a?(ActiveRecord::RecordNotFound) then APIError::RecordNotFound
              when exception.is_a?(ActiveRecord::RecordInvalid) then APIError::RecordInvalid
              when exception.is_a?(ShipxException) then APIError::RecordInvalid
              else APIError::SystemError
              end
  end

  def log!
    Rails.logger.error "ERROR >>>>>>>>>> Caught exception in api! #{@exception.inspect}"
    if additional_log_required?
      Rails.logger.error "ERROR >>>>>>>>>> #{exception.backtrace.inspect}" if exception.respond_to?(:backtrace)
      ExceptionNotifier.notify_exception(exception) if Rails.application.config.shipx_notify_exception && status!=APIError::Forbidden
    end
  end

  def additional_log_required?
    exception.is_a?(APIError) ? exception.unknown? : status == APIError::SystemError
  end

  def exception_hash
    _message = (status == APIError::SystemError) ? APIError::SYSTEM_ERROR_MSG : exception.message.presence || APIError::UNKNOWN_ERROR_MSG
    _code = exception.respond_to?(:code) && exception.code.presence || APIError::UNKNOWN_ERROR_CODE
    _message = _message.gsub(/\n/, ', ')
    { message: _message, errorcode: _code }
  end
end

module Shipx
  class AutotrackFailure < StandardError
  end
end
