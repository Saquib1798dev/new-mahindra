class SampleExternalRatingLaneMatch
  ### duplicates the behavior of the out-of-the-box lane matching
  def lane_matched?(input)
    rating_rule, rateable = input[:rating_rule], input[:rateable]
    return if rateable.blank? || rating_rule.blank?

    if rateable.is_a?(SuppServiceOrderBill)
      [rateable.facility_id, rateable.executed_facility_id, nil].include?(rating_rule.facility_id)
    else
      rating_rule.lane_is_selectable?(rating_rule.arc(rateable), rating_rule.origin_data_for_lane_matching(rateable), rating_rule.destination_data_for_lane_matching(rateable))
    end
  end
end
