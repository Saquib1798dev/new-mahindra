<xsl:stylesheet version="1.0"
xmlns:xsl="http://www.w3.org/1999/XSL/Transform">
<xsl:output method="text"/>
<xsl:template match="/eventable">
Dear Customer,

Please be advised that your goods have reached <xsl:value-of select="event-location"/> on <xsl:value-of select="reached-at"/>.

Trip # <xsl:value-of select="number"/>
Vehicle # <xsl:value-of select="vehicle-number"/>

Should you have any questions or comments regarding this delivery, please contact us.
--
Powered by www.shipx.in
</xsl:template>
</xsl:stylesheet>

