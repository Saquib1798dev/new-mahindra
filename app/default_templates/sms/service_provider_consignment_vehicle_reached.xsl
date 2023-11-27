<xsl:stylesheet version="1.0"
xmlns:xsl="http://www.w3.org/1999/XSL/Transform">
<xsl:output method="text"/>
<xsl:template match="/eventable">
Consignment# <xsl:value-of select="number"/> has Recorded Vehicle Reached At <b><xsl:value-of select="event-location"/>.</b>
Origin: <xsl:value-of select="origin-full-name"/> & Destination: <xsl:value-of select="destination-full-name"/>
<xsl:if test="is-full-load = 'true'"> for <xsl:value-of select="truck-category-name"/></xsl:if>
(<xsl:value-of select="weight"/>&#160;<xsl:value-of select="weight-measure"/>).
</xsl:template>
</xsl:stylesheet>
