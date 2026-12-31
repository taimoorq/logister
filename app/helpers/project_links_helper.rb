# frozen_string_literal: true

# The words of the Linked projects page and the Link a project task.
module ProjectLinksHelper
  def project_connections_sentence(connections)
    name = connections.project.name
    incoming = connections.incoming.size
    outgoing = connections.outgoing.size
    parts = []
    parts << "#{counted(incoming, 'project')} #{incoming == 1 ? 'sends' : 'send'} requests to #{name}" if incoming.positive?
    parts << "#{incoming.positive? ? 'it' : name} sends requests to #{counted(outgoing, 'project')}" if outgoing.positive?
    state = parts.any? ? "#{parts.to_sentence(two_words_connector: ', and ')}." : "#{name} isn’t linked to another project yet."
    purpose = connections.receives_requests? ? "from an app to its backend and back" : "from this app to its backend and back"

    "#{state} Linking lets you follow one failed request #{purpose}."
  end

  # "iOS app · production to production"
  def project_connection_words(connection)
    pairs = connection.pairs.map { |source, target| "#{source} to #{target}" }
    [ connection.peer.integration_label, pairs.to_sentence ].join(" · ")
  end

  # The environment of this page's project that a look at the evidence starts from.
  def project_connection_environment(connection, incoming:)
    source, target = connection.pairs.first
    incoming ? target : source
  end

  def project_unlink_facts(project, connection)
    source, target = [ connection.link.source_project, connection.link.target_project ].map(&:name)
    pairs = connection.pairs.map { |from, to| "#{from} to #{to}" }.to_sentence
    {
      stops: "Issues in #{source} and #{target} stop showing each other’s requests.",
      deleted: "This link and the environments it matches (#{pairs}).",
      stays: "Both projects, everything they have received, and who can open them. #{project.name} keeps its other links."
    }
  end
end
