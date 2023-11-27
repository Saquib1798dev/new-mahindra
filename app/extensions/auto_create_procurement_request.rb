class AutoCreateProcurementRequest
  def auto_create_procurement_request_offline(quote)
    return nil unless quote.is_a?(Quote) && quote.is_ftl?
    Request.transaction do 
      procurement_request = quote.build_new_procurement_request
      if procurement_request
        procurement_request.current_user = quote.current_user.presence || quote.creator
        procurement_request.save!
      end
    end
  end
end
