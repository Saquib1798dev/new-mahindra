<xsl:stylesheet version="1.0"
xmlns:xsl="http://www.w3.org/1999/XSL/Transform">
<xsl:output method="text"/>
<xsl:template match="/eventable">
Vehicle <xsl:value-of select="vehicle-number"/> is Arriving to <xsl:value-of select="event-location"/> for Trip# <xsl:value-of select="number"/>.
</xsl:template>
</xsl:stylesheet>
