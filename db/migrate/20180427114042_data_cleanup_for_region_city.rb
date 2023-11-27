class DataCleanupForRegionCity < ActiveRecord::Migration
  def up
  	region_details = RegionDetail.where("city is not null OR city !=''")
  	region_details.each do |rd|
  		city_arr = rd.city.split(',')
  		city_str = city_arr.first.strip
  		st_str = city_arr.last.strip
  		st_name = State.get_state_name(st_str)
  		rd.city = city_str
  		rd.state = st_name
  		rd.save!(validate: false)
  	end
  end
end
