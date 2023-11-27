namespace :purge do 
  desc 'Consigment purge' 
  task :consignment, [:num_consignments_per_day_to_purge,:num_of_days_in_past_to_ignore_for_purging] do |t, args| 
    num_consignments_per_day_to_purge = args[:num_consignments_per_day_to_purge].to_i
    num_of_days_in_past_to_ignore_for_purging = args[:num_of_days_in_past_to_ignore_for_purging].to_i

    require File.expand_path(File.dirname(__FILE__) + "/../../config/environment")
    lrs=Lr.where(archive: false).where(:state => [Lr::DELIVERED,Lr::CANCELED]).where(["last_event_at < ?", (Date.today - num_of_days_in_past_to_ignore_for_purging)]).order("last_event_at").limit(num_consignments_per_day_to_purge)
    lrs.each do |lr| 
      begin
        lr.move_to_archive
      rescue Exception=>e
        Rails.logger.warn "Cannot purge consignment #{lr.id} . #{e.message}"  
      end
    end
  end
end
