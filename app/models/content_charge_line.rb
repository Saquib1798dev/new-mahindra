class ContentChargeLine < ActiveRecord::Base
	belongs_to :charge_line_item
	belongs_to :content, class_name: 'LrContent', foreign_key: :lr_content_id
	belongs_to :product_category, class_name: 'CategoryCode'
end

# == Schema Information
#
# Table name: content_charge_lines
#
#  id                  :integer          not null, primary key
#  lr_content_id       :integer
#  charge_line_item_id :integer
#  product_category_id :integer
#
# Indexes
#
#  index_content_charge_lines_on_charge_line_item_id  (charge_line_item_id)
#  index_content_charge_lines_on_lr_content_id        (lr_content_id)
#
