<xsl:stylesheet version="1.0"
xmlns:xsl="http://www.w3.org/1999/XSL/Transform">
<xsl:output method="text"/>
<xsl:template match="/eventable">
Trip# <xsl:value-of select="number"/> has been docked in <xsl:value-of select="event-location"/> (Dock #:<xsl:value-of select="current-dock-number"/>) on <xsl:value-of select="occcured-at"/>.
</xsl:template>
</xsl:stylesheet>
