module PodsToZipHelper
	def self.add_pods_to_zip_file(tos, zip_file_name)
    count_files_added_in_zip = 0
    tmp_files = []
    Zip::File.open(zip_file_name, Zip::File::CREATE) do |zipfile|
      tos.uniq.each do |to| 
        attachment = to.pod_attachment
        if attachment.present?
          to_no = to.number
          attachment_id = attachment.id
          document = attachment.document
          next if document.blank?
          filename_with_path= document.path
          tmp_file = Tempfile.new("pod_zip")
          tmp_files << tmp_file
          document.copy_to_local_file(document.default_style, tmp_file.path)
          if tmp_file.size > 0
            zipfile.add("#{to_no}_delivery_image_#{attachment_id}#{File.extname(filename_with_path)}", tmp_file.path) 
            count_files_added_in_zip += 1
          end
          tmp_file&.close
        end
      end
    end
    tmp_files.map(&:unlink) # clean up
    count_files_added_in_zip
  end
end