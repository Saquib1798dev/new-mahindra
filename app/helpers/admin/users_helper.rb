module Admin::UsersHelper
  def all_possible_facilities(user)
    if user.facility_id.nil? 
      []
    else
      user.facility.company.facilities
    end
  end

  def setup_service_provider_user(user)
    user.tap { |user|
      user.build_facility if user.facility.blank?
      user.facility.build_company if user.facility.company.blank?
    }
  end
end
