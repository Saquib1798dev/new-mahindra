class TripTypewiseLinehallRateupdate
  def get_valid_contract(params)
    contracts = params[:contracts]
    chargable = params[:chargable]
    if chargable.present? && chargable.respond_to?(:requestable_for_billing) && chargable.requestable_for_billing.is_a?(Manifest)
      procurement_type = chargable.requestable_for_billing.procurement_type
      contracts = contracts.select{ |ct| ct.category == procurement_type}
      contracts.compact.uniq.flatten
    else
      contracts
    end
  end
end
