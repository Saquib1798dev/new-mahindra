<xsl:stylesheet version="1.0"
xmlns:xsl="http://www.w3.org/1999/XSL/Transform">
<xsl:output method="text"/>
<xsl:template match="/eventable">
Trip # <xsl:value-of select="number"/> have reached <xsl:value-of select="event-location"/> on <xsl:value-of select="reached-at"/>
</xsl:template>
</xsl:stylesheet>
