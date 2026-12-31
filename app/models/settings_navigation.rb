# frozen_string_literal: true

# The pages of one settings area (a project's settings, instance settings, an
# account), in the order the side navigation and the overview list them. The
# settings frame reads it to draw the navigation, the breadcrumb and the phone's
# back link, so an area only says which pages it has and which one is open.
class SettingsNavigation
  # attention marks a page that needs a look; the side navigation puts a dot on it.
  Item = Data.define(:key, :label, :path, :icon, :attention) do
    def initialize(attention: false, **attributes)
      super
    end
  end
  Group = Data.define(:label, :items)

  OVERVIEW_KEY = :overview

  attr_reader :label, :aria_label, :overview, :groups, :current_key

  def self.item(key, label, path, icon: nil, attention: false)
    Item.new(key: key.to_sym, label: label, path: path, icon: icon, attention: attention)
  end

  def self.group(label, *items)
    Group.new(label: label, items: items.flatten.compact)
  end

  # label is what the area is called in the breadcrumb and the back link
  # ("Settings", "Instance settings"); aria_label names the navigation landmark
  # when that needs more words ("Project settings").
  def initialize(label:, overview_path:, groups:, current: OVERVIEW_KEY, aria_label: nil, overview_label: "Overview", overview_icon: :dashboard)
    @label = label
    @aria_label = aria_label.presence || label
    @overview = self.class.item(OVERVIEW_KEY, overview_label, overview_path, icon: overview_icon)
    @groups = groups.reject { |group| group.items.empty? }
    @current_key = current.to_sym
  end

  def items
    groups.flat_map(&:items)
  end

  def overview?
    current_key == OVERVIEW_KEY
  end

  def current?(item)
    item.key == current_key
  end

  def current_item
    return overview if overview?

    items.find { |item| current?(item) }
  end

  # Where the open page sits: the area, then the page. The overview has no trail.
  def crumbs
    return [] if overview?

    [ [ label, overview.path ], [ current_item&.label, nil ] ].reject { |text, _path| text.blank? }
  end
end
