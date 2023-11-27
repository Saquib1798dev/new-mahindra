class Rating < ActiveRecord::Base
  belongs_to :service_provider
end

# == Schema Information
#
# Table name: ratings
#
#  id                       :integer          not null, primary key
#  service_provider_id      :integer
#  origin                   :string(255)
#  destination              :string(255)
#  star                     :integer
#  supports_online_tracking :boolean          default(TRUE)
#  supports_pickup          :boolean          default(TRUE)
#  supports_delivery        :boolean          default(TRUE)
#  free_insurance_limit     :integer
#  created_at               :datetime
#  updated_at               :datetime
#
# Indexes
#
#  index_ratings_on_service_provider_id  (service_provider_id)
#
