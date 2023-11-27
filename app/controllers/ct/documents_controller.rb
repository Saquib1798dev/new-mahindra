# == Schema Information
#
# Table name: ct_documents
#
#  id                 :integer          not null, primary key
#  operator_id        :integer
#  created_at         :datetime         not null
#  updated_at         :datetime         not null
#  sheet_file_name    :string(255)
#  sheet_content_type :string(255)
#  sheet_file_size    :integer
#  sheet_updated_at   :datetime
#

class Ct::DocumentsController < DesktopController
  def new
    @document = Ct::Document.new
  end

  def create
    @document = Ct::Document.create(params[:document])
    @document.sync_content
  end
end
