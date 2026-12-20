import io
import os
import unittest
from unittest.mock import patch

import x


@patch.dict(os.environ, {"X_READ_PROVIDER": "blipbird", "TWITTERAPI_KEY": "old"}, clear=True)
class ApiTests(unittest.TestCase):
    @patch("urllib.request.OpenerDirector.open")
    def test_user_cursor_is_outside_data(self, send):
        os.environ["BLIPBIRD_API_KEY"] = "timeline"
        send.side_effect = [
            io.BytesIO(b'{"data":{"tweets":[{"id":"1"}]},"has_next_page":true,"next_cursor":"a+b"}'),
            io.BytesIO(b'{"data":{"tweets":[{"id":"2"}]}}'),
        ]
        posts = x.paginate("/twitter/user/last_tweets", {"userName": "demo"}, 2)
        self.assertEqual([p["id"] for p in posts], ["1", "2"])
        request = send.call_args.args[0]
        self.assertEqual(request.full_url,
                         "https://api.blipbird.com/twitter/user/last_tweets?userName=demo&cursor=a%2Bb")
        self.assertEqual(request.get_header("X-api-key"), "timeline")

    @patch.object(x, "resolve_key")
    def test_no_legacy_key_file_fallback(self, legacy):
        with self.assertRaisesRegex(SystemExit, "BLIPBIRD_API_KEY"):
            x.api_connection()
        legacy.assert_not_called()

    @patch("urllib.request.OpenerDirector.open")
    def test_default_still_reads_flat_pages(self, send):
        del os.environ["X_READ_PROVIDER"]
        send.return_value = io.BytesIO(b'{"tweets":[{"id":"5"}]}')
        self.assertEqual(x.paginate("/twitter/tweet/advanced_search", {}, 1), [{"id": "5"}])
        self.assertEqual(send.call_args.args[0].host, "api.twitterapi.io")
