class RateRevisionImport < BaseImport
  FIELDS = { 'id'                                      => {:mandatory => true, :title=>'RatingRuleIds'},
             'forward_transportation_charges_per_unit' => {:title=>'Charge'},
             'min_charges'                             => {:title=>'MinimumCharge'},
             'fixed_charges'                           => {:title=>'FixedCharge'},
             'start_date'                              => {:mandatory => true, :title=>'EffStartDate'},
             'higher_unit_limit'                       => {title: 'DailyFreeKms'}
           }

  CONFIG = { model: RatingRule, type: :transaction, save_method: :rate_revision_attributes }

end
