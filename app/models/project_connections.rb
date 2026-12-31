# frozen_string_literal: true

# The projects linked to one project, in both directions, for the Linked
# projects page. Only links whose other project the person can open are here:
# the rest are not theirs to know about.
class ProjectConnections
  # One linked project: `pairs` are the matched environments, and `manageable`
  # says whether the person may open its settings.
  Connection = Data.define(:link, :peer, :pairs, :manageable) do
    def related_requests? = peer.cross_project_correlations_enabled?
  end

  attr_reader :project, :user

  def initialize(project:, user:)
    @project = project
    @user = user
  end

  # Projects that send requests to this one.
  def incoming
    @incoming ||= links.select { |link| link.target_project_id == project.id }.map { |link| connection(link, link.source_project) }
  end

  # Projects this one sends requests to.
  def outgoing
    @outgoing ||= links.select { |link| link.source_project_id == project.id }.map { |link| connection(link, link.target_project) }
  end

  def all
    incoming + outgoing
  end

  def any?
    all.any?
  end

  # Mobile apps send requests and never receive them.
  def receives_requests?
    !(project.integration_android? || project.integration_ios?)
  end

  def looking_for_related_requests?
    project.cross_project_correlations_enabled?
  end

  # Whether the admins of this Logister turned the feature on.
  def available?
    ProjectCorrelationPolicy.instance_enabled?
  end

  # Linked projects that have it turned off, so nothing matches yet.
  def waiting_on
    all.reject(&:related_requests?).uniq(&:peer)
  end

  private

  def links
    @links ||= begin
      visible = user.accessible_projects.select(:id)
      ProjectLink.touching(project)
                 .where(source_project_id: visible, target_project_id: visible)
                 .includes(:source_project, :target_project)
                 .order(:created_at)
                 .to_a
    end
  end

  def connection(link, peer)
    pairs = link.environment_pairs.map { |pair| [ pair["source"], pair["target"] ] }
    Connection.new(link: link, peer: peer, pairs: pairs, manageable: peer.managed_by?(user))
  end
end
