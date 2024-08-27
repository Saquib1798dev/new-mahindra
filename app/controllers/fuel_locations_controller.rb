class FuelLocationsController < ApplicationController

   before_action :login_required
   before_action :only => [:index, :new, :edit, :update, :delete] {|c| c.authorize_filter([:can_manage_fuel_locations]) }

  def index
    @fuel_locations = FuelLocation.where(:company_id => [current_company.id, nil]).order('created_at DESC').paginate :page => params[:page], :per_page => 15
    respond_to do |format|
      format.html # index.html.erb
      format.json { render json: @fuel_locations }
    end
  end
  
  def new
    @fuel_location = FuelLocation.new
    respond_to do |format|
      format.html # new.html.erb
    end
  end

  def edit
    @fuel_location = FuelLocation.find(params[:id])
  end

  def create
  	@fuel_location = FuelLocation.new(params[:fuel_location])
    respond_to do |format|
      locations = params[:location_ids]
      if locations.present?
        build_fuel_location_details(@fuel_location, locations)
      end
     if @fuel_location.save
        format.html { redirect_to fuel_locations_path, notice: 'Fuel Location was successfully created.' }
      else
        format.html { render action: "new" }
      end
    end
  end

  def update
    @fuel_location = FuelLocation.find(params[:id])
    locations = params[:location_ids]
      if locations.present?
        @fuel_location.fuel_location_details.delete_all
        build_fuel_location_details(@fuel_location, locations)
      end
    respond_to do |format|
      if @fuel_location.update_attributes(params[:fuel_location])
        format.html { redirect_to fuel_locations_path, notice: 'Fuel Location was successfully updated.' }
      else
        format.html { render action: "edit" }
      end
    end
  end

  def destroy
    @fuel_location = FuelLocation.find(params[:id])
    respond_to do |format|
      if @fuel_location.destroy
        format.html { redirect_to fuel_locations_path, notice: 'Fuel Location Deleted.' }
      else
        format.html { redirect_to fuel_locations_path, error: 'Fuel Location not Deleted.'  }
      end
    end
  end

  def build_fuel_location_details(fuel_location, locations)
    locations.each do |k,v|
      fuel_location.fuel_location_details.build(location_name: v, location_id:  k) 
    end
  end

end
