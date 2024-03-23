<xsl:stylesheet version="1.0"
xmlns:xsl="http://www.w3.org/1999/XSL/Transform">
<xsl:output method="text"/>
<xsl:template match="/eventable">

Greetings from <xsl:value-of select="requester-name"/>,
A new RFP (RFPID:<xsl:value-of select="reference"/>) is now available. Kindly submit the rates on or before <xsl:value-of select="substring(due-at,0,12)"/>
Thank you
Team MLL
</xsl:template>
</xsl:stylesheet>
