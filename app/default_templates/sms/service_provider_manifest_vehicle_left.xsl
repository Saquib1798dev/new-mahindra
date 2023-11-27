<xsl:stylesheet version="1.0"
xmlns:xsl="http://www.w3.org/1999/XSL/Transform">
<xsl:output method="text"/>
<xsl:template match="/eventable">
Trip# <xsl:value-of select="number"/> Recorded Vehicle Left From <xsl:value-of select="event-location"/>.
</xsl:template>
</xsl:stylesheet>
