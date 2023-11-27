<xsl:stylesheet version="1.0" 
xmlns:xsl="http://www.w3.org/1999/XSL/Transform">
<xsl:output method="text"/>
<xsl:template match="/eventable">
Request# <xsl:value-of select="reference-number"/> booked with <xsl:value-of select="booked-with-service-provder-name"/>.
<xsl:value-of select="origin-full-name"/> to <xsl:value-of select="destination-full-name"/>.
<xsl:if test="is-ftl = 'true'"> for <xsl:value-of select="truck-details"/> truck(s)</xsl:if>
(<xsl:value-of select="chargable-weight"/>&#160;<xsl:value-of select="weight-measure"/>). 
Pickup: <xsl:value-of select="ready-for-pickup-at"/>.
</xsl:template>
</xsl:stylesheet>
