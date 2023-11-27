<xsl:stylesheet version="1.0"
xmlns:xsl="http://www.w3.org/1999/XSL/Transform">
<xsl:output method="text"/>
<xsl:template match="/eventable">
Vehicle placed successfully at <xsl:value-of select="occured-at"/> for <xsl:value-of select="requestable-number"/>.
<xsl:value-of select="origin-full-name"/> to <xsl:value-of select="destination-full-name"/>
<xsl:if test="is-full-load = 'true'"> for <xsl:value-of select="truck-category-name"/></xsl:if>
(<xsl:value-of select="weight"/>&#160;<xsl:value-of select="weight-measure"/>)
</xsl:template>
</xsl:stylesheet>

