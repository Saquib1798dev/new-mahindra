# == Schema Information
#
# Table name: saved_searches
#
#  id                 :integer          not null, primary key
#  name               :string(40)
#  query              :string(150)
#  model_name         :string(25)
#  engine_type        :string(10)
#  creator_company_id :integer
#  creator_id         :integer
#  updater_id         :integer
#  created_at         :datetime
#  updated_at         :datetime
#  referer            :string(80)
#  privilege_group_id :integer
#  facility_id        :integer
#  search_count       :integer
#  count_recorded_at  :datetime
#
# Indexes
#
#  index_saved_searches_on_facility_id_and_privilege_group_id  (facility_id,privilege_group_id)
#

class SavedSearchesController < DesktopController
  def new
    @model_name    = params[:model_name]
    @display_query = params[:display_query]
    @referer       = params[:referer]
    @saved_search  = current_user.saved_searches.build(:model_name => @model_name, :query => @display_query,
                                                       :creator_company_id => current_company.try(:id),
                                                       :referer => @referer,
                                                       :engine_type => SavedSearch::XAPIAN)

    render_facebox_block
  end

  def create
    @saved_search = current_user.saved_searches.new(params[:saved_search])
    respond_to do |format|
      if @saved_search.save
        format.html do 
          flash[:notice] = 'Your search query was saved successfully.'
          redirect_to entity_path
        end
        format.js do
          flash.now[:notice] = 'Your search query was saved successfully.'
        end
      else
        format.html { render :action => 'new'}
        format.js   { render_to_facebox :template => "/saved_searches/new" }
      end
    end
  end

  def destroy
    @saved_search = current_user.saved_searches.find(params[:id])
    respond_to do |format|
      if @saved_search.destroy
        format.html do
          flash[:error] = "Your search query was deleted."
          redirect_to_referer_or_default dashboard_path
        end
        format.js
      else
        format.html do
          flash[:error] = "Could not delete the search query."
          redirect_to_referer_or_default dashboard_path
        end
        format.js do
          flash.now[:error] = "Sorry, could not delete the search query."
        end
      end
    end
  end

  def search_count
    @saved_search = current_user.all_saved_searches.find(params[:id])
    @count = @saved_search.records_count(current_user)
  end
end
