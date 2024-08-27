module TagConcern
  extend ActiveSupport::Concern

  included do

    def self.configure_tag(options={})
      _purpose =  options[:purpose]
      manage_tag_const_name = _purpose.present? ? "MANAGE_TAG_FOR_#{_purpose.upcase}" : "MANAGE_TAG"
      self.const_set(manage_tag_const_name, [options[:manage_privileges]].flatten.compact)
      if _purpose.present?
        # Adding tag_relationships_name and tags_name attribute only for backward compatability. Else use only purpose to configure
        tag_relationships_name = options[:tag_relationships_name].presence || "#{_purpose}_tag_relationships".to_sym
        tags_name = options[:tags_name].presence || "#{_purpose}_tags".to_sym
        has_many tag_relationships_name.to_sym, -> { where({purpose: _purpose })}, as: :taggable, class_name: 'TagRelationship', dependent: :destroy
        has_many tags_name.to_sym, source: :tag, through: tag_relationships_name.to_sym, class_name: 'Tag'
        define_method ("#{_purpose}_tags_array") { self.tags_array(tags_name) }
        define_method ("#{_purpose}_tagged_with?") {|tag_str| self.tagged_with?(tag_str, tags_name) }
        define_method ("#{_purpose}_tag_with") {|tag| self.tag_with(tag, tags_name) }
        define_method ("#{_purpose}_tag_with_str") {|tag_str| self.tag_with_str(tag_str, tags_name) }
        define_method ("#{_purpose}_untag") {|tag| self.untag(tag, tags_name) }
        define_method ("#{_purpose}_untag_str") {|tag_str| self.untag_str(tag_str, tags_name) }
        define_method ("user_has_manage_#{_purpose}_tag_privilege?") {|user| self.user_has_manage_tag_privilege?(user, _purpose) }
        define_method ("remove_all_#{_purpose}_tags") { self.remove_all_tags(tag_relationships_name) }
        define_method ("create_tag_for_#{_purpose}") {|tag_ids, shipx_customer_id| self.create_tags(tag_ids, shipx_customer_id, tag_relationships_name, tags_name)}
        define_singleton_method ("find_by_#{_purpose}_tag") {|tags, shipx_customer_id| self.find_by_tag(tags, shipx_customer_id, tag_relationships_name)}
      else
        has_many :tag_relationships, -> { where(purpose: nil) }, as: :taggable, class_name: 'TagRelationship',dependent: :destroy
        # has_many :tag_relationships, as: :taggable, conditions: {purpose: nil},  dependent: :destroy
        has_many :tags, -> { order(:tag) }, through: :tag_relationships
      end
    end

    def create_tags(tag_ids, shipx_customer_id, tag_relationships_name, tags_name)
      tag_ids = tag_ids.presence || []

      self.remove_all_tags(tag_relationships_name)
      ci_tags = Tag.where(id: tag_ids, shipx_customer_id: shipx_customer_id).map(&:tag)

     ci_tags.each do |tag_str|
         self.tag_with_str(tag_str, tags_name)
     end
    end

    def self.find_by_tag(tags, shipx_customer_id, tag_relationships_name=:tag_relationships)
      # tags can be a tag_str / tag_str array / tag / tag array
      tag_ids = []
      tag_strs = []
      tags =  [tags].flatten
      tags.each do |tag|
        if tag.is_a?(Tag)
          tag_ids << tag.id
        else
          tag_strs << tag.to_s
        end
      end
      tag_ids.push(* Tag.where(shipx_customer_id: shipx_customer_id, tag: tag_strs).map(&:id))
      return tag_ids.present? ? self.joins(tag_relationships_name).where(tag_relationships: {tag_id: tag_ids.compact.uniq}) : []
    end
  end

  def user_has_manage_tag_privilege?(user, _purpose=nil)
    return false unless user.present?
    privilege_symbols = _purpose.present? ? self.class.const_get("MANAGE_TAG_FOR_#{_purpose.upcase}") : self.class.const_get('MANAGE_TAG')
    return true unless privilege_symbols.present?
    privilege_symbols.each do |ps|
      return true if user.has_privilege?(ps)
    end
    false
  end


  def tags_array(tags_name=:tags, user=nil)
    raise "Invalid taggable / tags. Source Code issue." unless(self.respond_to?(tags_name))
    self.send(tags_name).select{|_tag| user.blank? || _tag.shipx_customer_id == user.company_id }.map(&:tag)
  end

  def tagged_with?(tag_str, tags_name=:tags)
    tags_array(tags_name).include?(tag_str)
  end

  def tag_with(tag, tags_name=:tags)
    raise  "Invalid taggable / tags. Source Code issue." unless(self.respond_to?(tags_name))
    return true if self.send(tags_name).include?(tag) #returning true if already tagged.
    self.send(tags_name) << tag
  end

  def tag_with_str(tag_str, tags_name=:tags, shipx_customer=self.shipx_customer)
    tag = Tag.where(shipx_customer_id: shipx_customer&.id, tag: tag_str)
    raise "Tag not found" unless tag.present?
    tag_with(tag.first, tags_name)
  end

  def untag(tag, tags_name=:tags)
    raise "Invalid taggable / tags. Source Code issue." unless(self.respond_to?(tags_name))
    raise "Not tagged with this tag" unless self.send(tags_name).include?(tag)
    self.send(tags_name).delete(tag)
  end

  def untag_str(tag_str, tags_name=:tags, shipx_customer=self.shipx_customer)
    tag = Tag.where(shipx_customer_id: shipx_customer&.id, tag: tag_str)
    return "No such tag found" unless tag.present?
    untag(tag.first, tags_name)
  end

  def remove_all_tags(tag_relationships_name=:tag_relationships)
    self.send(tag_relationships_name).map(&:destroy)
  end

end
