class TransitUpdate < BaseImport
  FIELDS = { 'LR'          			=> {:mandatory => true, :modifier=>proc{|i,x,v| x.gsub('.0','') unless x.blank?}},
         'in_transit_location'      => {:mandatory => true},
         'transit_date_and_time'    => {:mandatory => true},
         'event'                	=> {title: 'Event', mandatory: true, modifier: proc{|i,x,v| x.underscorize.upcase if x.present?}},
         'notes'                	=> {}
        }

  CONFIG = { model: TransportOrder, type: :master }
end
