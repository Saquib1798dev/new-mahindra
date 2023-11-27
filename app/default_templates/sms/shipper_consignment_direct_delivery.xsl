<xsl:stylesheet version="1.0"
xmlns:xsl="http://www.w3.org/1999/XSL/Transform">
<xsl:output method="text"/>
<xsl:template match="/eventable">
Shipment <xsl:value-of select="number"/> marked as direct delivery in trip <xsl:value-of select="active-manifest-number" />.
</xsl:template>
</xsl:stylesheet>