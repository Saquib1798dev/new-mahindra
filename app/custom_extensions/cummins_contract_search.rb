class ContractSearch

  def fetch_contracts(params)
    chargable = params[:chargable]
    contracts = params[:contracts].presence || []
    return contracts unless chargable.is_a?(Lr) || chargable.is_a?(TripOrder)
    lr = chargable.is_a?(Lr) ? chargable : chargable.lrs.first
    reference = lr.try(:ref2).to_s.strip
    return contracts unless reference.present?
    matched_contracts = contracts.select { |c| Regexp.new(c.name.strip.gsub(/(:|\s).*/, ''), true).match(Regexp.new(reference.strip.delete(' ').gsub(/^*:.*/,''), true).to_s) }
    return matched_contracts if matched_contracts.present?
    return (lr.created_at > "2019-12-11 00:00:00 +0530".to_datetime) ? [] : contracts
  end

end
