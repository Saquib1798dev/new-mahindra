class Tag < ActiveRecord::Base
  #Truly polymorphic not supported. We need to define like this. In future, if we add tags for more models, we may need to add more of these
  SUPPORTED_MODELS={companies: 'Company', facilities: 'Facility', lanes: 'CoordinatePair', category_codes: 'CategoryCode', serviced_truck_categories: 'ServicedTruckCategory', users: "User"}
  belongs_to :shipx_customer, class_name: "Company"  #This is company which owns the tags. Company is not tagged with this tag.
  has_many :tag_relationships, dependent: :destroy
  SUPPORTED_MODELS.each do |k,v|
    has_many k.to_sym, through: :tag_relationships, source: :taggable, source_type: v
  end

  validates                 :tag, presence: true
  validates_uniqueness_of   :tag, scope: :shipx_customer_id, case_sensitive: false, message: ": Similar tag exists"
  before_validation        :strip_tag

  private
  def strip_tag
    tag.strip!
    self.tag_unique = tag
    self.tag_unique.sanitize_for_xml_json_key!
  end

end

# == Schema Information
#
# Table name: tags
#
#  id                :integer          not null, primary key
#  shipx_customer_id :integer
#  tag               :string(255)
#  creator_id        :integer
#  updater_id        :integer
#  created_at        :datetime         not null
#  updated_at        :datetime         not null
#  tag_unique        :string(255)
#
# Indexes
#
#  index_tags_on_shipx_customer_id_and_tag  (shipx_customer_id,tag)
#
